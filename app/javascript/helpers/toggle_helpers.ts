export function setPressed(button: HTMLButtonElement, pressed: boolean): void {
  button.ariaPressed = String(pressed);
  button.toggleAttribute("data-pressed", pressed);
}
