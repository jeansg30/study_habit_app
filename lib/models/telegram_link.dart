/// Configuración y estado de vinculación del bot de Telegram por usuario.
class TelegramLink {
  const TelegramLink({
    required this.userId,
    this.telegramChatId,
    this.telegramUsername = '',
    this.linkCode,
    this.linkCodeExpiresAt,
    this.timezone = 'America/Costa_Rica',
    this.morningTime = '08:00',
    this.eveningTime = '20:30',
    this.deliverableAlertDays = const [3, 1, 0],
    this.isEnabled = true,
  });

  final String userId;
  final int? telegramChatId;
  final String telegramUsername;
  final String? linkCode;
  final DateTime? linkCodeExpiresAt;
  final String timezone;
  final String morningTime;
  final String eveningTime;
  final List<int> deliverableAlertDays;
  final bool isEnabled;

  bool get isLinked => telegramChatId != null;

  bool get hasValidCode =>
      linkCode != null &&
      linkCode!.isNotEmpty &&
      linkCodeExpiresAt != null &&
      linkCodeExpiresAt!.isAfter(DateTime.now());

  factory TelegramLink.fromMap(Map<String, dynamic> map) {
    final rawDays = map['deliverable_alert_days'];
    final days = rawDays is List
        ? rawDays.map((e) => (e as num).toInt()).toList()
        : const <int>[3, 1, 0];

    return TelegramLink(
      userId: map['user_id'] as String,
      telegramChatId: (map['telegram_chat_id'] as num?)?.toInt(),
      telegramUsername: (map['telegram_username'] as String?) ?? '',
      linkCode: map['link_code'] as String?,
      linkCodeExpiresAt: map['link_code_expires_at'] != null
          ? DateTime.parse(map['link_code_expires_at'] as String).toLocal()
          : null,
      timezone: (map['timezone'] as String?) ?? 'America/Costa_Rica',
      morningTime: (map['morning_time'] as String?) ?? '08:00',
      eveningTime: (map['evening_time'] as String?) ?? '20:30',
      deliverableAlertDays: days,
      isEnabled: (map['is_enabled'] as bool?) ?? true,
    );
  }

  TelegramLink copyWith({
    String? userId,
    int? telegramChatId,
    bool clearChatId = false,
    String? telegramUsername,
    String? linkCode,
    bool clearLinkCode = false,
    DateTime? linkCodeExpiresAt,
    String? timezone,
    String? morningTime,
    String? eveningTime,
    List<int>? deliverableAlertDays,
    bool? isEnabled,
  }) {
    return TelegramLink(
      userId: userId ?? this.userId,
      telegramChatId:
          clearChatId ? null : (telegramChatId ?? this.telegramChatId),
      telegramUsername: telegramUsername ?? this.telegramUsername,
      linkCode: clearLinkCode ? null : (linkCode ?? this.linkCode),
      linkCodeExpiresAt: clearLinkCode
          ? null
          : (linkCodeExpiresAt ?? this.linkCodeExpiresAt),
      timezone: timezone ?? this.timezone,
      morningTime: morningTime ?? this.morningTime,
      eveningTime: eveningTime ?? this.eveningTime,
      deliverableAlertDays: deliverableAlertDays ?? this.deliverableAlertDays,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}
