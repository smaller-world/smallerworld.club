import {
  AlertBridgeController,
  ButtonBridgeController,
  HapticBridgeController,
  // @ts-expect-error - Untyped package
} from "@joemasilotti/bridge-components";
import {
  AlertController,
  DismissableController,
  IntersectionController,
  ScrollIntoFocusController,
} from "stimulus-library";
import { VisibilityController } from "stimulus-use";

import AccordionController from "./accordion_controller";
import AppSettingsBridgeController from "./app_settings_bridge_controller";
import { application } from "./application";
import AsyncItemController from "./async_item_controller";
import AsyncSubmissionController from "./async_submission_controller";
import AutoclickController from "./autoclick_controller";
import AutoplayController from "./autoplay_controller";
import CheckableProxyController from "./checkable_proxy_controller";
import CheckboxMirrorController from "./checkbox_mirror_controller";
import ClearableFileInputController from "./clearable_file_input_controller";
import ClickController from "./click_controller";
import ClickTrackingController from "./click_tracking_controller";
import ClipboardController from "./clipboard_controller";
import ComboboxController from "./combobox_controller";
import ConfettiController from "./confetti_controller";
import ConnectionController from "./connection_controller";
import CreateWorldFormController from "./create_world_form_controller";
import CurrentTimeZoneInputController from "./current_time_zone_input_controller";
import DeliveredNotificationsBridgeController from "./delivered_notifications_bridge_controller";
import DevicePushTokenFormController from "./device_push_token_form_controller";
import DialogController from "./dialog_controller";
import DisableWhileSubmittingController from "./disable_while_submitting_controller";
import DisabledController from "./disabled_controller";
import DropdownMenuController from "./dropdown_menu_controller";
import EmojiMartController from "./emoji_mart_controller";
import EmojiSelectController from "./emoji_select_controller";
import EventController from "./event_controller";
import ExpandController from "./expand_controller";
import FieldErrorController from "./field_error_controller";
import FlashTextController from "./flash_text_controller";
import FontWeightPreviewController from "./font_weight_preview_controller";
import FormDirtyController from "./form_dirty_controller";
import ForwardEventController from "./forward_event_controller";
import FrameReloadController from "./frame_reload_controller";
import FrameResetController from "./frame_reset_controller";
import ImageStackController from "./image_stack_controller";
import InputGroupAddonController from "./input_group_addon_controller";
import LandingCarouselController from "./landing_carousel_controller";
import LexxyEditorController from "./lexxy_editor_controller";
import LightboxController from "./lightbox_controller";
import MediaStatusController from "./media_status_controller";
import MessagingPlatformDropdownController from "./messaging_platform_dropdown_controller";
import MirrorSelectedRadioGroupItemController from "./mirror_selected_radio_group_item_controller";
import NotificationBadgeCountBridgeController from "./notification_badge_count_bridge_controller";
import NotificationPermissionBridgeController from "./notification_permission_bridge_controller";
import NotificationTokenBridgeController from "./notification_token_bridge_controller";
import NotificationsStatusController from "./notifications_status_controller";
import PageLoadBridgeController from "./page_load_bridge_controller";
import PhoneNumberInputController from "./phone_number_input_controller";
import PhoneNumberVerificationFormController from "./phone_number_verification_form_controller";
import PopoverController from "./popover_controller";
import PostDraftController from "./post_draft_controller";
import PostDraftInfoController from "./post_draft_info_controller";
import PostFormNotificationsPreviewController from "./post_form_notifications_preview_controller";
import PostFormRecipientControlsController from "./post_form_recipient_controls_controller";
import PostFormSharingKeyTypeDefaultsController from "./post_form_sharing_key_type_defaults_controller";
import PostFormSharingNotificationDefaultsController from "./post_form_sharing_notification_defaults_controller";
import PostFormTypeController from "./post_form_type_controller";
import PostTimestampController from "./post_timestamp_controller";
import ReportFormController from "./report_form_controller";
import ReturnToSelfController from "./return_to_self_controller";
import SelectAllController from "./select_all_controller";
import SelectController from "./select_controller";
import StreamedLogMessageController from "./streamed_log_message_controller";
import StreamedToastController from "./streamed_toast_controller";
import SubmitController from "./submit_controller";
import ToasterController from "./toaster_controller";
import ToggleController from "./toggle_controller";
import ToggleGroupController from "./toggle_group_controller";
import TooltipController from "./tooltip_controller";
// @ts-expect-error - Untyped package
import TransitionController from "./transition_controller";
import TransitionGroupController from "./transition_group_controller";
import TurnstileController from "./turnstile_controller";
import UppyController from "./uppy_controller";
import UppyGroupController from "./uppy_group_controller";
import WorldNewPostDialogController from "./world_new_post_dialog_controller";
import WorldPostFiltersFormController from "./world_post_filters_form_controller";
import WorldsEntranceController from "./worlds_entrance_controller";

// == Library helpers
application.register("turnstile", TurnstileController);
application.register("tooltip", TooltipController);
application.register("toaster", ToasterController);

// == General helpers
application.register("alert", AlertController);
application.register("connection", ConnectionController);
application.register("autoclick", AutoclickController);
application.register("autoplay", AutoplayController);
application.register("media-status", MediaStatusController);
application.register("frame-reload", FrameReloadController);
application.register("frame-reset", FrameResetController);
application.register("submit", SubmitController);
application.register(
  "disable-while-submitting",
  DisableWhileSubmittingController,
);
application.register("intersection", IntersectionController);
application.register("click", ClickController);
application.register("click-tracking", ClickTrackingController);
application.register("flash-text", FlashTextController);
application.register("disabled", DisabledController);
application.register("clipboard", ClipboardController);
application.register("confetti", ConfettiController);
application.register("transition-group", TransitionGroupController);
application.register("transition", TransitionController); // eslint-disable-line @typescript-eslint/no-unsafe-argument
application.register("async-item", AsyncItemController);
application.register("field-error", FieldErrorController);
application.register("expand", ExpandController);
application.register("event", EventController);
application.register("lightbox", LightboxController);
application.register("forward-event", ForwardEventController);
application.register("checkable-proxy", CheckableProxyController);
application.register("checkbox-mirror", CheckboxMirrorController);
application.register(
  "mirror-selected-radio-group-item",
  MirrorSelectedRadioGroupItemController,
);
application.register("return-to-self", ReturnToSelfController);
application.register("async-submission", AsyncSubmissionController);
application.register("dismissable", DismissableController);
application.register("notifications-status", NotificationsStatusController);
application.register("page-visibility", VisibilityController);
application.register("select-all", SelectAllController);
application.register("scroll-into-focus", ScrollIntoFocusController);

// == Bridge Components
/* eslint-disable @typescript-eslint/no-unsafe-argument */
application.register("alert-bridge", AlertBridgeController);
application.register("button-bridge", ButtonBridgeController);
application.register("haptic-bridge", HapticBridgeController);
application.register(
  "notification-token-bridge",
  NotificationTokenBridgeController,
);
/* eslint-enable @typescript-eslint/no-unsafe-argument */
application.register(
  "delivered-notifications-bridge",
  DeliveredNotificationsBridgeController,
);
application.register("page-load-bridge", PageLoadBridgeController);
application.register(
  "notification-permission-bridge",
  NotificationPermissionBridgeController,
);
application.register(
  "notification-badge-count-bridge",
  NotificationBadgeCountBridgeController,
);
application.register("app-settings-bridge", AppSettingsBridgeController);

// == General components
application.register("accordion", AccordionController);
application.register("toggle", ToggleController);
application.register("toggle-group", ToggleGroupController);
application.register("font-weight-preview", FontWeightPreviewController);
application.register("form-dirty", FormDirtyController);
application.register("clearable-file-input", ClearableFileInputController);
application.register("current-time-zone-input", CurrentTimeZoneInputController);
application.register("emoji-select", EmojiSelectController);
application.register("phone-number-input", PhoneNumberInputController);
application.register("combobox", ComboboxController);
application.register("input-group-addon", InputGroupAddonController);
application.register("lexxy-editor", LexxyEditorController);
application.register("uppy", UppyController);
application.register("uppy-group", UppyGroupController);
application.register("select", SelectController);
// application.register("radio", RadioController);
application.register("dropdown-menu", DropdownMenuController);
application.register("dialog", DialogController);
application.register("emoji-mart", EmojiMartController);
application.register("image-stack", ImageStackController);
application.register("streamed-log-message", StreamedLogMessageController);
application.register("streamed-toast", StreamedToastController);
application.register("popover", PopoverController);

// == Specific components
application.register("device-push-token-form", DevicePushTokenFormController);
application.register("worlds-entrance", WorldsEntranceController);
application.register("world-post-filters-form", WorldPostFiltersFormController);
application.register("world-new-post-dialog", WorldNewPostDialogController);
application.register("create-world-form", CreateWorldFormController);
application.register("post-timestamp", PostTimestampController);
application.register("post-draft", PostDraftController);
application.register("post-draft-info", PostDraftInfoController);
application.register("post-form-type", PostFormTypeController);
application.register(
  "post-form-notifications-preview",
  PostFormNotificationsPreviewController,
);
application.register(
  "post-form-recipient-controls",
  PostFormRecipientControlsController,
);
application.register(
  "post-form-sharing-key-type-defaults",
  PostFormSharingKeyTypeDefaultsController,
);
application.register(
  "post-form-sharing-notification-defaults",
  PostFormSharingNotificationDefaultsController,
);
application.register("report-form", ReportFormController);
application.register(
  "messaging-platform-dropdown",
  MessagingPlatformDropdownController,
);
application.register(
  "phone-number-verification-form",
  PhoneNumberVerificationFormController,
);
application.register("landing-carousel", LandingCarouselController);
