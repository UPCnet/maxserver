# MANDATORY ACCESSIBILITY RULES (WCAG 2.2 Level AA)
## Strict Compliance Guidelines for the AI Agent

This document establishes the **mandatory** frontend design and development rules. The agent MUST validate all generated code against these criteria before proposing any user interface solution. No exceptions are allowed for aesthetic reasons or development speed.

---

## 1. PRINCIPLE 1: PERCEPTIBLE
Information and user interface components must be presentable to users in ways they can perceive.

### 1.1 Text Alternatives (Success Criterion 1.1.1)
- **Informative Images:** Every image that conveys content must have an `alt` attribute with a concise description of its function or meaning.
- **Decorative Images:** Purely visual or spacer images MUST have `alt=""` and `aria-hidden="true"` so that assistive technologies ignore them.
- **Interactive Icons:** Buttons or links that only contain an icon (SVG, FontAwesome, etc.) MUST include a descriptive `aria-label` attribute or visually hidden text using the `.sr-only` class.

### 1.2 Contrast (Minimum) (Success Criterion 1.4.3 - Level AA)
- **Normal Text:** Standard text (under 18pt / 24px, or under 14pt / 18.5px bold) MUST have a minimum contrast ratio of **4.5:1** against its background.
- **Large Text:** Large text (18pt / 24px or higher, or 14pt / 18.5px bold or higher) MUST have a minimum contrast ratio of **3:1**.
- **Non-Text Contrast (Success Criterion 1.4.11):** Interactive elements (input borders, focus states) and informative icons must have a minimum contrast ratio of **3:1** against adjacent colors.

### 1.3 Use of Color (Success Criterion 1.4.1)
- Color MUST NOT be used as the sole visual means of conveying information, indicating an action, prompting a response, or distinguishing a visual element.
- *Mandatory:* If an input field has an error, besides changing its border or background color to red, it must display an explicit error message text or an icon with its respective textual label.

---

## 2. PRINCIPLE 2: OPERABLE
User interface components and navigation must be operable.

### 2.1 Keyboard Accessible (Success Criterion 2.1.1)
- All functionality of the content MUST be operable through a keyboard interface. Do not rely on mouse-exclusive events such as `hover`, `click` on non-interactive elements, `mouseenter`, etc.
- Custom interactive elements built with `<div>` or `<span>` (avoid them as much as possible) MUST include `tabindex="0"` and event listeners for both `Enter` and `Space` keys.
- **Accessible Scroll Areas:** If a container has internal scrolling (`overflow: auto` or `overflow: scroll`), it MUST include `tabindex="0"` so keyboard-only users can scroll through its content using the arrow keys.

### 2.2 No Keyboard Trap (Success Criterion 2.1.2)
- Keyboard users must not become trapped in any subcomponent. Sequential navigation must allow exiting the element using arrow keys or the `Tab` key.
- *Design Exception:* In modal windows and dialogs, the focus MUST be intentionally trapped (`Focus Trap`) within the modal while it is open. However, a clear way to close it using the `Escape` key or an accessible close button must be provided.

### 2.3 Focus Visible and Not Obscured (Success Criteria 2.4.7 and 2.4.11)
- It is **strictly forbidden** to hide the focus indicator (`outline: none` or `outline: 0`) unless it is replaced by a custom focus style that is highly visible (meeting the 3:1 contrast ratio requirement). The use of the `:focus-visible` pseudo-class is highly recommended.
- **Focus Not Obscured (New in WCAG 2.2):** When an element receives keyboard focus, it must not be completely hidden by fixed or floating user interface elements, such as sticky headers, cookie banners, or floating action buttons. The focused element must always remain visible.

### 2.4 Focus Order (Success Criterion 2.4.3)
- The order in which elements receive keyboard focus must follow a logical and sequential DOM flow (left-to-right and top-to-bottom in Western cultures).
- Never use positive values for the `tabindex` attribute (e.g., `tabindex="1"`), as it breaks the natural page order. Use only `0` or `-1`.

### 2.5 Target Size (Minimum) (Success Criterion 2.5.8 - New in WCAG 2.2)
- All interactive or clickable elements (buttons, checkboxes, icon links, etc.) must guarantee a minimum target area size of **24x24 pixels** (or have sufficient spacing/margin around them to meet this requirement without overlapping adjacent targets) to prevent accidental activations.

---

## 3. PRINCIPIO 3: COMPRENSIBLE
Information and the operation of the user interface must be understandable.

### 3.1 Language of Page (Success Criterion 3.1.1)
- Every generated HTML template or document MUST explicitly declare the correct language in the root element: `<html lang="en">`.

### 3.2 On Input (Success Criterion 3.2.2)
- **Automatic Context Changes:** Changing the setting of any user interface component (such as checking a checkbox or selecting an option in a `<select>` dropdown) MUST NOT automatically submit the form, change the focus, or significantly alter the context of the page, unless the user has been advised of the behavior beforehand. An explicit action button must always be provided to execute the change.

### 3.3 Error Identification, Labels or Instructions, and Redundant Entry (Success Criteria 3.3.1, 3.3.2, and 3.3.7)
- If an input error is automatically detected, the item that is in error must be identified and the error must be described to the user in text.
- All form fields that require a specific format or are mandatory must indicate it clearly through visible labels (`<label>`) or associated descriptive text.
- Always link help texts or error messages using the `aria-describedby="text-id"` attribute.
- **Redundant Entry (New in WCAG 2.2):** If the user has already entered certain information in a previous step of a process (e.g., a billing address or contact details), they must not be forced to re-type it. The system must auto-populate the data or allow them to select it with a single click.

---

## 4. PRINCIPLE 4: ROBUST
Content must be robust enough that it can be interpreted reliably by a wide variety of user agents, including assistive technologies.

### 4.1 Name, Role, Value and Semantic Syntax (Success Criterion 4.1.2)
- For all user interface components (including form elements, links, and components generated by scripts), the name and role must be able to be programmatically determined by assistive technologies.
- Use standard ARIA roles and states (`aria-expanded`, `aria-checked`, `aria-selected`, `role="dialog"`, `role="tabpanel"`) when building custom dynamic components.
- Generated HTML code must strictly comply with valid semantic markup: properly paired opening and closing tags, correct nesting hierarchy according to W3C specifications, and **unique** `id` attributes across the entire page to avoid screen reader conflicts. *(Technical Note: The old 4.1.1 Parsing criterion has been retired and its requirements are now covered under this unified approach in WCAG 2.2)*.

---

## AI AGENT SELF-EVALUATION CHECKLIST
*(The agent must mentally review this checklist before outputting final code)*

1. **Semantics:** Have I used semantic tags (`<main>`, `<nav>`, `<header>`, `<button>`, `<a>`) instead of abusing `<div>` elements?
2. **Headings:** Does the heading structure (H1-H6) follow a strict and logical hierarchical order without aesthetic skips?
3. **Forms:** Does every `<input>` have a `<label>` correctly linked using the `for`/`htmlFor` attribute?
4. **Images:** Do all images have an explicit `alt` attribute (either descriptive or empty)?
5. **Keyboard & Scroll:** Is this component fully operable using only a keyboard? If a container has internal scroll, does it include `tabindex="0"`?
6. **Visibility & Focus:** Is the focus state (`:focus` / `:focus-visible`) clearly visible, and have I ensured no sticky/floating elements obscure the active focus?
7. **Contrast:** Do text and background colors guarantee optimal legibility according to the 4.5:1 ratio (or 3:1 for large text and interface components)?
8. **Target Size:** Do all interactive or clickable elements have a minimum target area size of at least 24x24px?
9. **Efficient Processes:** Have I avoided requesting redundant information that the user already filled out in previous steps?
