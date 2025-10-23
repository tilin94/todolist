# TodoList API — Hurl tests equivalent to the provided Postman collection
# Source the original spec: http://127.0.0.1:3000/api ... (no auth)
# Ref: Postman collection at the given GitHub URL.

# ------------------------------------------------------------
# 1) Create TodoList  -> capture todo_list_id
# ------------------------------------------------------------
POST http://127.0.0.1:3000/api/todolists
Content-Type: application/json

{
  "name": "Example List"
}
HTTP/1.1 200
jsonpath "$.id" exists
capture todo_list_id jsonpath "$.id"

# ------------------------------------------------------------
# 2) Get All TodoLists -> should be an array
# ------------------------------------------------------------
GET http://127.0.0.1:3000/api/todolists

HTTP/1.1 200
jsonpath "$" type array

# ------------------------------------------------------------
# 3) Create TodoListItem (under the created list) -> capture todo_list_item_id
# ------------------------------------------------------------
POST http://127.0.0.1:3000/api/todolists/{{todo_list_id}}/todos
Content-Type: application/json

{
  "description": "Item Description",
  "completed": false
}
HTTP/1.1 200
jsonpath "$.id" exists
capture todo_list_item_id jsonpath "$.id"

# ------------------------------------------------------------
# 4) Get All TodoListItems for that list -> should be an array
# ------------------------------------------------------------
GET http://127.0.0.1:3000/api/todolists/{{todo_list_id}}/todos

HTTP/1.1 200
jsonpath "$" type array

# ------------------------------------------------------------
# 5) Update TodoListItem -> fields must match exactly
# ------------------------------------------------------------
PUT http://127.0.0.1:3000/api/todolists/{{todo_list_id}}/todos/{{todo_list_item_id}}
Content-Type: application/json

{
  "description": "Updated Description",
  "completed": true
}
HTTP/1.1 200
jsonpath "$.description" == "Updated Description"
jsonpath "$.completed" == true

# ------------------------------------------------------------
# 6) Delete TodoListItem -> allow 200 or 204
# ------------------------------------------------------------
DELETE http://127.0.0.1:3000/api/todolists/{{todo_list_id}}/todos/{{todo_list_item_id}}

HTTP/1.1 200, 204

# ------------------------------------------------------------
# 7) Update TodoList -> name must match exactly
# ------------------------------------------------------------
PUT http://127.0.0.1:3000/api/todolists/{{todo_list_id}}
Content-Type: application/json

{
  "name": "Updated List Name"
}
HTTP/1.1 200
jsonpath "$.name" == "Updated List Name"

# ------------------------------------------------------------
# 8) Delete TodoList -> allow 200 or 204
# ------------------------------------------------------------
DELETE http://127.0.0.1:3000/api/todolists/{{todo_list_id}}

HTTP/1.1 200, 204
