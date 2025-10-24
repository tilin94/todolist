# Design System

## Mobile-First Approach

### Breakpoints (Tailwind CSS)

```css
/* Default: < 640px (mobile) */
sm:   640px   /* Small tablets */
md:   768px   /* Tablets */
lg:   1024px  /* Laptops */
xl:   1280px  /* Desktops */
2xl:  1536px  /* Large screens */
```

### Design Principles

1. **Mobile-first**: Design for smallest screen first
2. **Progressive enhancement**: Add complexity for larger screens
3. **Touch-friendly**: 44x44px minimum tap targets
4. **Responsive typography**: Scale with viewport
5. **Accessible**: WCAG 2.1 AA compliance

## DaisyUI Component Library

### Available Components

- **Buttons**: btn, btn-primary, btn-secondary, btn-accent
- **Cards**: card, card-body, card-title
- **Forms**: input, select, textarea, checkbox, radio
- **Alerts**: alert, alert-success, alert-error, alert-warning
- **Modals**: modal, modal-box, modal-action
- **Navigation**: navbar, menu, breadcrumbs
- **Data Display**: table, badge, stat
- **Loading**: loading, skeleton

### Theme Configuration

DaisyUI themes available:
- light (default)
- dark
- cupcake
- bumblebee
- emerald
- corporate

Apply theme:
```html
<html data-theme="light">
```

### Color Palette

```css
primary:   oklch(49.12% 0.3096 275.75)
secondary: oklch(69.71% 0.329 342.55)
accent:    oklch(76.76% 0.184 183.61)
neutral:   oklch(var(--n))
base-100:  oklch(100% 0 0)
info:      oklch(70.76% 0.221 233.96)
success:   oklch(64.8% 0.15 160)
warning:   oklch(84.71% 0.199 83.87)
error:     oklch(65.72% 0.199 27.33)
```

### Typography Scale

```css
text-xs:   0.75rem  (12px)
text-sm:   0.875rem (14px)
text-base: 1rem     (16px)
text-lg:   1.125rem (18px)
text-xl:   1.25rem  (20px)
text-2xl:  1.5rem   (24px)
text-3xl:  1.875rem (30px)
text-4xl:  2.25rem  (36px)
```

### Spacing Scale

```css
0:   0
1:   0.25rem  (4px)
2:   0.5rem   (8px)
3:   0.75rem  (12px)
4:   1rem     (16px)
5:   1.25rem  (20px)
6:   1.5rem   (24px)
8:   2rem     (32px)
10:  2.5rem   (40px)
12:  3rem     (48px)
16:  4rem     (64px)
```

## Layout Patterns

### Container Widths

```html
<!-- Fluid (default) -->
<div class="container mx-auto px-4">

<!-- Fixed max-width -->
<div class="max-w-7xl mx-auto px-4">
```

### Grid System

```html
<!-- Responsive grid -->
<div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
  <div>Column 1</div>
  <div>Column 2</div>
  <div>Column 3</div>
</div>
```

### Flexbox Patterns

```html
<!-- Center content -->
<div class="flex items-center justify-center min-h-screen">
  <div>Centered content</div>
</div>

<!-- Responsive stack -->
<div class="flex flex-col md:flex-row gap-4">
  <div>Item 1</div>
  <div>Item 2</div>
</div>
```

## Component Examples

### Button

```html
<button class="btn btn-primary">Primary Button</button>
<button class="btn btn-secondary">Secondary</button>
<button class="btn btn-outline">Outline</button>
<button class="btn btn-sm">Small</button>
<button class="btn btn-lg">Large</button>
```

### Card

```html
<div class="card bg-base-100 shadow-xl">
  <div class="card-body">
    <h2 class="card-title">Card Title</h2>
    <p>Card content goes here</p>
    <div class="card-actions justify-end">
      <button class="btn btn-primary">Action</button>
    </div>
  </div>
</div>
```

### Form Input

```html
<label class="form-control w-full max-w-xs">
  <div class="label">
    <span class="label-text">Name</span>
  </div>
  <input type="text" placeholder="Type here" class="input input-bordered w-full" />
  <div class="label">
    <span class="label-text-alt">Helper text</span>
  </div>
</label>
```

### Alert

```html
<div class="alert alert-success">
  <svg>...</svg>
  <span>Your changes have been saved!</span>
</div>
```

## Accessibility Guidelines

### Semantic HTML

- Use proper heading hierarchy (h1 → h6)
- Use `<button>` for actions, `<a>` for navigation
- Use `<label>` for all form inputs
- Use ARIA attributes when needed

### Keyboard Navigation

- All interactive elements focusable
- Visible focus indicators
- Logical tab order
- Escape key closes modals

### Screen Readers

- Alt text for all images
- ARIA labels for icon buttons
- Skip navigation links
- Semantic landmarks

### Color Contrast

- Minimum 4.5:1 for normal text
- Minimum 3:1 for large text
- Minimum 3:1 for UI components

## Hotwire/Turbo Integration

### Turbo Frames

```html
<turbo-frame id="todo_list_<%= @todo_list.id %>">
  <%= render @todo_list %>
</turbo-frame>
```

### Turbo Streams

```html
<!-- app/views/todo_lists/create.turbo_stream.erb -->
<turbo-stream action="append" target="todo_lists">
  <template>
    <%= render @todo_list %>
  </template>
</turbo-stream>
```

### Stimulus Controllers

```javascript
// app/javascript/controllers/todo_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["item"]

  toggle(event) {
    this.itemTarget.classList.toggle("completed")
  }
}
```

## Development Tools

### Tailwind Inspector

Add to development:
```html
<!-- Shows all Tailwind classes applied -->
<div class="debug-screens"></div>
```

### DaisyUI Theme Switcher

```javascript
// Toggle theme
document.documentElement.setAttribute('data-theme', 'dark')
```
