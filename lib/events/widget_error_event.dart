/** A widget load, show, or hide operation failed. */
class WidgetErrorEvent {
  String? widgetId;

  String reason;

  WidgetErrorEvent(this.widgetId, this.reason);
}
