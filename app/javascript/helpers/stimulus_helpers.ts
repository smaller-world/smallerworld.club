import { type Controller } from "@hotwired/stimulus";

export const updateActions = (
  element: HTMLElement,
  update: (actions: DOMTokenList) => void,
): void => {
  const parser = document.createElement("div");
  if (element.dataset.action) {
    parser.className = element.dataset.action;
  }
  update(parser.classList);
  if (parser.className) {
    element.dataset.action = parser.className;
  } else {
    delete element.dataset.action;
  }
};

export const addBeforeCacheAction = (
  controller: Controller<HTMLElement>,
  action: string,
): void => {
  updateActions(controller.element, (actions) => {
    actions.add(
      `turbo:before-cache@document->${controller.identifier}#${action}`,
    );
  });
};

export const addAction = (
  controller: Controller<HTMLElement>,
  event: string,
  action: string,
): void => {
  updateActions(controller.element, (actions) => {
    actions.add(`${event}->${controller.identifier}#${action}`);
  });
};

export const removeAction = (
  controller: Controller<HTMLElement>,
  event: string,
  action: string,
): void => {
  updateActions(controller.element, (actions) => {
    actions.remove(`${event}->${controller.identifier}#${action}`);
  });
};

export const waitForTransitionAnimations = async (
  ...elements: HTMLElement[]
): Promise<void> => {
  const transitions = elements
    .flatMap((el) => el.getAnimations())
    .filter((animation) => animation instanceof CSSTransition);
  await Promise.allSettled(transitions.map(({ finished }) => finished));
};
