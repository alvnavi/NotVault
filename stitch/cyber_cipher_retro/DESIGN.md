```markdown
# Design System Document: Retro-Future Security Interface

## 1. Overview & Creative North Star: "The Neon Vault"
The Creative North Star for this design system is **"The Neon Vault."** This concept blends the impenetrable weight of a physical safe with the ethereal, high-fidelity aesthetic of 80s-inspired futurism. 

To move beyond the "standard app" look, we reject the rigid, flat grid. Instead, we utilize **Intentional Asymmetry** and **Layered Depth**. Imagine the UI not as a flat screen, but as a series of illuminated glass panes floating in a dark, atmospheric void. By overlapping elements and using extreme typographic contrast (pairing the technical precision of *Space Grotesk* with the friendly geometry of *Plus Jakarta Sans*), we create a premium, editorial feel that signals both high security and high style.

---

## 2. Colors & Surface Philosophy
Our palette is rooted in the "Midnight" spectrum, punctuated by high-energy neon signals.

### Color Roles
- **Primary (`#3fff81`):** "Cyber-Lime." Reserved for success states, primary actions, and secure indicators.
- **Secondary (`#c080ff`):** "Electric Purple." Used for secondary navigation, branding elements, and encryption-related visuals.
- **Tertiary (`#ffa44f`):** "Retro Orange." A tactical accent for warnings, high-priority alerts, or "Copy to Clipboard" actions.
- **Neutral Base (`#0c0c1f`):** The deep "Midnight" foundation that provides the necessary contrast for our glow effects.

### The "No-Line" Rule
**Explicit Instruction:** Do not use 1px solid borders to define sections. Traditional borders feel "cheap" and "boxed in." Boundaries must be defined strictly through:
1.  **Background Shifts:** Placing a `surface-container-low` component against a `surface` background.
2.  **Tonal Transitions:** Using subtle `0.5` or `1` spacing gaps to let the background bleed through.

### Surface Hierarchy & Nesting
Treat the UI as a physical stack. 
*   **Base:** `surface` (#0c0c1f)
*   **Secondary Content:** `surface-container-low` (#111127)
*   **Interactive Cards:** `surface-container` (#17172f)
*   **Active/Floating States:** `surface-bright` (#292948)

### The "Glass & Gradient" Rule
To achieve the premium "Retro Modern" feel, main CTAs and "Vault Statistics" should utilize **Signature Textures**. 
*   **CTA Gradients:** Transition from `primary` (#3fff81) to `primary-container` (#0cf172) at a 135-degree angle.
*   **Glassmorphism:** Use `surface-variant` (#23233f) at 60% opacity with a `20px` backdrop-blur for floating action buttons or modal overlays.

---

## 3. Typography: The Editorial Contrast
We use a tri-font strategy to balance technical authority with modern readability.

*   **Display & Headlines (Plus Jakarta Sans):** Used for large headers and brand moments. The wide apertures feel modern and premium.
    *   *Headline-LG:* 2rem, tight letter-spacing (-0.02em).
*   **Body & Titles (Manrope):** The workhorse. Used for password lists and settings. It provides the "Clarity" required for a security app.
    *   *Body-MD:* 0.875rem, increased line-height (1.5) for legibility.
*   **Labels (Space Grotesk):** This is our "Technical" voice. Used for metadata, password strength meters, and hex codes. Its monospaced feel evokes the "Retro" coding aesthetic.

---

## 4. Elevation & Depth: Tonal Layering
Traditional drop shadows are forbidden. We use **Ambient Shadows** and **Tonal Lift**.

*   **The Layering Principle:** To lift a card, do not add a shadow; instead, move it from `surface-container` to `surface-container-high`.
*   **Ambient Glow:** When a floating effect is required (e.g., a biometric prompt), use a shadow tinted with the `primary` color (#3fff81) at 8% opacity with a `32px` blur. It should look like a soft neon glow, not a grey shadow.
*   **The "Ghost Border" Fallback:** If a container lacks contrast, apply the `outline-variant` (#46465c) at **15% opacity**. This creates a "whisper" of an edge that feels sophisticated.

---

## 5. Components & Signature Elements

### Buttons
*   **Primary:** Gradient fill (`primary` to `primary-container`). Roundedness `full`. 
*   **Secondary:** Glassmorphic (`surface-variant` at 40% opacity) with a `Ghost Border`.
*   **Interaction:** On press, apply a subtle `inner-shadow` and scale the button to 98% to provide a "tactile click" feel.

### Input Fields
*   **Styling:** Forgo the four-sided box. Use a `surface-container-highest` background with a `2px` bottom-only accent in `primary` when focused.
*   **Feedback:** Error states use `error` (#ff7351) with a soft 4px outer glow (bloom).

### Cards & Vault Items
*   **Rule:** No dividers. Separate items using `8px` (spacing-2) of vertical margin.
*   **Eye Candy:** Password strength is shown via a micro-animated gradient bar that "pulses" when the vault is unlocked.

### Signature Component: The "Secure Pulse" Icon
Icons in this system should not be flat. Apply a `2px` bloom (soft outer glow) using their respective accent color (e.g., a Purple lock icon with a Purple glow). This mimics the look of a vintage CRT monitor or high-end neon tube.

---

## 6. Do’s and Don’ts

### Do:
*   **Use Intentional Asymmetry:** Align large headlines to the left while keeping action buttons floating to the right to create visual tension.
*   **Embrace the "Bloom":** Use subtle glow effects on active icons to emphasize the "Retro" aesthetic.
*   **Layer with Purpose:** Always check if a background color shift can replace a line.

### Don’t:
*   **Don't use pure white:** All "on-surface" text should be `on-surface` (#e5e3ff), which is a very pale lavender-blue. Pure white (#FFFFFF) is too harsh for this dark theme.
*   **Don't use 100% Opaque Borders:** This kills the "Glass" illusion.
*   **Don't Overcrowd:** This is a premium experience. Use the Spacing Scale (specifically `8`, `12`, and `16`) to let elements breathe. Security feels more "stable" when it isn't cramped.

---

## 7. Designer's Note on Micro-interactions
The "Premium Tactile Feel" is achieved through motion. When unlocking the vault, elements should not just "appear"; they should **stagger-fade** in from bottom to top with a "spring" easing. Glass surfaces should have a slight parallax effect when the user tilts the device, enhancing the 3D layered experience.```