import 'parking_listing.dart';
import 'booking.dart';

class PendingAssistantAction {
  final String actionType;
  final String summary;
  final Map<String, dynamic> payload;

  PendingAssistantAction({
    required this.actionType,
    required this.summary,
    required this.payload,
  });

  factory PendingAssistantAction.fromJson(Map<String, dynamic> json) {
    return PendingAssistantAction(
      actionType: (json['action_type'] ?? '') as String,
      summary: (json['summary'] ?? '') as String,
      payload: Map<String, dynamic>.from(json['payload'] ?? const {}),
    );
  }

  Map<String, dynamic> toJson() => {
        'action_type': actionType,
        'summary': summary,
        'payload': payload,
      };
}

class AssistantChatEntry {
  final String id;
  final String role; // 'user' | 'assistant'
  final String content;
  final String? intent;
  final String inputMode;
  final List<ParkingListing> listings;
  final List<BookingModel> bookings;
  final Map<String, dynamic>? earnings;
  final PendingAssistantAction? pendingAction;

  AssistantChatEntry({
    required this.id,
    required this.role,
    required this.content,
    this.intent,
    this.inputMode = 'text',
    this.listings = const [],
    this.bookings = const [],
    this.earnings,
    this.pendingAction,
  });
}
