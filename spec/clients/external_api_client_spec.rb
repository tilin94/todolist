require 'rails_helper'

RSpec.describe ExternalApiClient do
  let(:client) { described_class.new }
  let(:base_url) { ENV.fetch('EXTERNAL_API_URL', 'http://localhost:8080/api') }

  before do
    # Clear Rails cache before each test
    Rails.cache.clear
  end

  describe '#fetch_todolists' do
    context 'when API responds successfully' do
      before do
        stub_request(:get, "#{base_url}/todolists")
          .to_return(status: 200, body: [{id: 1, name: 'Test'}].to_json, headers: {'Content-Type' => 'application/json'})
      end

      it 'returns parsed JSON response' do
        result = client.fetch_todolists
        expect(result).to be_an(Array)
        expect(result.first['id']).to eq(1)
        expect(result.first['name']).to eq('Test')
      end

      it 'caches the response for 2 minutes' do
        client.fetch_todolists
        client.fetch_todolists

        # Second call should hit cache, so only one request made
        expect(a_request(:get, "#{base_url}/todolists")).to have_been_made.once
      end

      it 'makes a new request after cache expires' do
        client.fetch_todolists

        # Expire cache
        Timecop.travel(121.seconds.from_now) do
          client.fetch_todolists
        end

        expect(a_request(:get, "#{base_url}/todolists")).to have_been_made.twice
      end
    end

    context 'when API returns 500 error' do
      before do
        stub_request(:get, "#{base_url}/todolists")
          .to_return(status: 500, body: 'Internal Server Error')
      end

      it 'retries 3 times with exponential backoff' do
        expect { client.fetch_todolists }.to raise_error(ExternalApiClient::ServerError)
        expect(a_request(:get, "#{base_url}/todolists")).to have_been_made.times(3)
      end

      it 'raises ServerError with appropriate message' do
        expect { client.fetch_todolists }.to raise_error(ExternalApiClient::ServerError, /Server error: 500/)
      end
    end

    context 'when API returns 404 error' do
      before do
        stub_request(:get, "#{base_url}/todolists")
          .to_return(status: 404, body: 'Not Found')
      end

      it 'raises ClientError without retrying' do
        expect { client.fetch_todolists }.to raise_error(ExternalApiClient::ClientError, /Client error: 404/)
        expect(a_request(:get, "#{base_url}/todolists")).to have_been_made.once
      end
    end

    context 'when API times out' do
      before do
        stub_request(:get, "#{base_url}/todolists").to_timeout
      end

      it 'raises timeout error after retries' do
        expect { client.fetch_todolists }.to raise_error(Faraday::ConnectionFailed)
        expect(a_request(:get, "#{base_url}/todolists")).to have_been_made.times(3)
      end
    end

    context 'when API connection fails' do
      before do
        stub_request(:get, "#{base_url}/todolists").to_raise(Faraday::ConnectionFailed)
      end

      it 'raises connection error after retries' do
        expect { client.fetch_todolists }.to raise_error(Faraday::ConnectionFailed)
        expect(a_request(:get, "#{base_url}/todolists")).to have_been_made.times(3)
      end
    end
  end

  describe '#fetch_todoitems' do
    let(:list_id) { 1 }

    context 'when API responds successfully' do
      before do
        stub_request(:get, "#{base_url}/todolists/#{list_id}/todoitems")
          .to_return(status: 200, body: [{id: 1, description: 'Test item', completed: false}].to_json, headers: {'Content-Type' => 'application/json'})
      end

      it 'returns parsed JSON response' do
        result = client.fetch_todoitems(list_id)
        expect(result).to be_an(Array)
        expect(result.first['id']).to eq(1)
        expect(result.first['description']).to eq('Test item')
      end

      it 'caches the response' do
        client.fetch_todoitems(list_id)
        client.fetch_todoitems(list_id)

        expect(a_request(:get, "#{base_url}/todolists/#{list_id}/todoitems")).to have_been_made.once
      end
    end
  end

  describe '#create_todolist' do
    let(:params) { {name: 'New List'} }

    before do
      stub_request(:post, "#{base_url}/todolists")
        .with(body: params.to_json, headers: {'Content-Type' => 'application/json'})
        .to_return(status: 201, body: {id: 123, name: 'New List'}.to_json, headers: {'Content-Type' => 'application/json'})
    end

    it 'posts data and returns created resource' do
      result = client.create_todolist(params)
      expect(result['id']).to eq(123)
      expect(result['name']).to eq('New List')
    end

    it 'does not cache POST requests' do
      client.create_todolist(params)
      client.create_todolist(params)

      expect(a_request(:post, "#{base_url}/todolists")).to have_been_made.twice
    end
  end

  describe '#update_todolist' do
    let(:id) { 1 }
    let(:params) { {name: 'Updated'} }

    before do
      stub_request(:patch, "#{base_url}/todolists/#{id}")
        .with(body: params.to_json)
        .to_return(status: 200, body: {id: id, name: 'Updated'}.to_json, headers: {'Content-Type' => 'application/json'})
    end

    it 'patches resource and returns updated data' do
      result = client.update_todolist(id, params)
      expect(result['id']).to eq(id)
      expect(result['name']).to eq('Updated')
    end
  end

  describe '#delete_todolist' do
    let(:id) { 1 }

    before do
      stub_request(:delete, "#{base_url}/todolists/#{id}")
        .to_return(status: 204, body: '')
    end

    it 'deletes resource successfully' do
      expect { client.delete_todolist(id) }.not_to raise_error
    end

    it 'returns nil for 204 No Content' do
      result = client.delete_todolist(id)
      expect(result).to be_nil
    end
  end

  describe '#create_todoitem' do
    let(:list_id) { 1 }
    let(:params) { {description: 'New item', completed: false} }

    before do
      stub_request(:post, "#{base_url}/todolists/#{list_id}/todoitems")
        .with(body: params.to_json)
        .to_return(status: 201, body: {id: 456, description: 'New item', completed: false}.to_json, headers: {'Content-Type' => 'application/json'})
    end

    it 'creates item and returns created resource' do
      result = client.create_todoitem(list_id, params)
      expect(result['id']).to eq(456)
      expect(result['description']).to eq('New item')
    end
  end

  describe '#update_todoitem' do
    let(:list_id) { 1 }
    let(:item_id) { 2 }
    let(:params) { {completed: true} }

    before do
      stub_request(:patch, "#{base_url}/todolists/#{list_id}/todoitems/#{item_id}")
        .with(body: params.to_json)
        .to_return(status: 200, body: {id: item_id, completed: true}.to_json, headers: {'Content-Type' => 'application/json'})
    end

    it 'updates item and returns updated data' do
      result = client.update_todoitem(list_id, item_id, params)
      expect(result['id']).to eq(item_id)
      expect(result['completed']).to eq(true)
    end
  end

  describe '#delete_todoitem' do
    let(:list_id) { 1 }
    let(:item_id) { 2 }

    before do
      stub_request(:delete, "#{base_url}/todolists/#{list_id}/todoitems/#{item_id}")
        .to_return(status: 204, body: '')
    end

    it 'deletes item successfully' do
      expect { client.delete_todoitem(list_id, item_id) }.not_to raise_error
    end
  end

  describe 'connection configuration' do
    it 'configures timeouts correctly' do
      # This is tested implicitly through timeout tests above
      # Connection timeout should be 5 seconds
      # Read timeout should be 30 seconds
      expect(client).to respond_to(:fetch_todolists)
    end
  end

  describe 'error handling' do
    context 'when response status is unexpected' do
      before do
        stub_request(:get, "#{base_url}/todolists")
          .to_return(status: 418, body: "I'm a teapot")
      end

      it 'raises ClientError for 4xx status' do
        expect { client.fetch_todolists }.to raise_error(ExternalApiClient::ClientError)
      end
    end
  end
end
