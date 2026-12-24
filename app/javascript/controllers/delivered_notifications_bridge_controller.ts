import { BridgeComponent } from "@hotwired/hotwire-native-bridge";

const uuid = /^[\da-f]{8}-[\da-f]{4}-[\da-f]{4}-[\da-f]{4}-[\da-f]{12}$/i;

export default class DeliveredNotificationsBridgeController extends BridgeComponent<HTMLFormElement> {
  static component = "delivered-notifications";
  static values = { limit: Number };
  declare readonly limitValue: number;

  private identifiers: string[] = [];

  list(): void {
    if (document.hidden || this.limitValue < 1) return;

    this.send<{ identifiers: string[] }>("list", {}, ({ data }) => {
      if (!Array.isArray(data.identifiers) || document.hidden) return;

      this.identifiers = data.identifiers.filter(
        (id) => typeof id === "string" && uuid.test(id),
      );
      for (let i = 0; i < this.identifiers.length; i += this.limitValue) {
        const batch = this.identifiers.slice(i, i + this.limitValue);
        this.element.addEventListener(
          "formdata",
          ({ formData }) => {
            for (const id of batch) formData.append("notification_ids[]", id);
          },
          { once: true },
        );
        this.element.requestSubmit();
      }
    });
  }

  remove({
    detail,
  }: CustomEvent<{ payload: { revoked_notification_ids: string[] } }>): void {
    const revoked = detail.payload.revoked_notification_ids;
    if (!Array.isArray(revoked)) return;

    const identifiers = this.identifiers.filter((id) =>
      revoked.includes(id.toLowerCase()),
    );
    if (identifiers.length) this.send("remove", { identifiers });
  }
}
