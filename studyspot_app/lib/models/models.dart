// Data classes that mirror the JSON sent by the backend.

String _s(dynamic v) => v?.toString() ?? '';
int? _i(dynamic v) =>
    v == null ? null : (v is int ? v : int.tryParse(v.toString()));
double? _d(dynamic v) => v == null
    ? null
    : (v is num ? v.toDouble() : double.tryParse(v.toString()));
List<String> _list(dynamic v) =>
    (v as List? ?? []).map((e) => e.toString()).toList();
DateTime? _date(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

class AppUser {
  AppUser({
    required this.id,
    required this.fullName,
    required this.role,
    this.email,
    this.specialty,
    this.level,
    this.age,
    this.city,
    this.bio = '',
    this.birthDate,
    this.phone,
  });
  final String id;
  final String fullName;
  final String role; // STUDENT or OWNER
  final String? email;
  final String? specialty;
  final String? level;
  final int? age;
  final String? city;
  final String bio;
  final DateTime? birthDate;
  final String? phone;

  bool get isOwner => role == 'OWNER';

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: _s(j['id']),
    fullName: _s(j['fullName']),
    role: _s(j['role']),
    email: j['email'] as String?,
    specialty: j['specialty'] as String?,
    level: j['level'] as String?,
    age: _i(j['age']),
    city: j['city'] as String?,
    bio: _s(j['bio']),
    birthDate: _date(j['birthDate']),
    phone: j['phone'] as String?,
  );

  /// "Engineering · Year 2 · 20 y/o"
  String get subtitle => [
    specialty,
    level,
    if (age != null) '$age y/o',
  ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
}

class PriceItem {
  PriceItem(this.label, this.price);
  final String label;
  final String price;
}

class ClaimChannel {
  ClaimChannel(this.channel, this.destination);
  final String channel; // EMAIL or PHONE
  final String destination; // masked, e.g. bo**@hub.tn
}

class Spot {
  Spot.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      name = _s(j['name']),
      type = _s(j['type']),
      description = _s(j['description']),
      address = _s(j['address']),
      city = _s(j['city']),
      lat = _d(j['lat']),
      lng = _d(j['lng']),
      phone = _s(j['phone']),
      email = _s(j['email']),
      website = _s(j['website']),
      openingHours = _s(j['openingHours']),
      prices = (j['prices'] as List? ?? [])
          .map((p) => PriceItem(_s(p['label']), _s(p['price'])))
          .toList(),
      amenities = _list(j['amenities']),
      photos = _list(j['photos']),
      status = _s(j['status']),
      openNow = j['openNow'] as bool?,
      seatsTotal = _i(j['seatsTotal']),
      seatsAvailable = _i(j['seatsAvailable']),
      source = _s(j['source']),
      sourceUrl = _s(j['sourceUrl']),
      hasOwner = j['hasOwner'] == true,
      isMine = j['isMine'] == true,
      distanceKm = _d(j['distanceKm']),
      claimChannels = (j['claimChannels'] as List? ?? [])
          .map((c) => ClaimChannel(_s(c['channel']), _s(c['destination'])))
          .toList();

  final String id,
      name,
      type,
      description,
      address,
      city,
      phone,
      email,
      website,
      openingHours,
      status,
      source,
      sourceUrl;
  final double? lat, lng, distanceKm;
  final List<PriceItem> prices;
  final List<String> amenities, photos;
  final bool? openNow;
  final int? seatsTotal, seatsAvailable;
  final bool hasOwner, isMine;
  final List<ClaimChannel> claimChannels;

  String get typeLabel => switch (type) {
    'CAFE' => 'Café',
    'LIBRARY' => 'Library',
    _ => 'Coworking space',
  };
  String get place => [address, city].where((s) => s.isNotEmpty).join(', ');
}

class GroupMember {
  GroupMember(this.id, this.fullName);
  final String id, fullName;
}

class StudyGroup {
  StudyGroup.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      name = _s(j['name']),
      specialty = _s(j['specialty']),
      level = _s(j['level']),
      description = _s(j['description']),
      meetingPlace = _s(j['meetingPlace']),
      isOnline = j['isOnline'] == true,
      days = (j['days'] as List? ?? []).map((e) => _i(e) ?? 0).toList(),
      startTime = _s(j['startTime']),
      endTime = _s(j['endTime']),
      nextSession = _date(j['nextSession']),
      maxMembers = _i(j['maxMembers']) ?? 0,
      memberCount = _i(j['memberCount']) ?? 0,
      members = (j['members'] as List? ?? [])
          .map((m) => GroupMember(_s(m['id']), _s(m['fullName'])))
          .toList(),
      creatorId = _s(j['creatorId']),
      ageMin = _i(j['ageRange']?['min']),
      ageMax = _i(j['ageRange']?['max']),
      isMember = j['isMember'] == true,
      isAdmin = j['isAdmin'] == true,
      match = _i(j['match']),
      whatsappLink = _s(j['whatsappLink']),
      meetingLink = _s(j['meetingLink']),
      myRequestStatus = j['myRequestStatus'] as String?,
      conversationId = j['conversationId'] as String?,
      distanceKm = _d(j['distanceKm']),
      pendingRequests = _i(j['pendingRequests']) ?? 0;

  final String id,
      name,
      specialty,
      level,
      description,
      meetingPlace,
      startTime,
      endTime,
      whatsappLink,
      meetingLink;
  final bool isOnline, isMember, isAdmin;
  final List<int> days;
  final DateTime? nextSession;
  final int maxMembers, memberCount, pendingRequests;
  final List<GroupMember> members;
  final String creatorId;
  final int? ageMin, ageMax, match;
  final String? myRequestStatus, conversationId;
  final double? distanceKm;

  bool get isFull => memberCount >= maxMembers;
}

class MyRequest {
  MyRequest.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      status = _s(j['status']),
      reason = _s(j['reason']),
      sentAt = _date(j['sentAt']),
      group = StudyGroup.fromJson(j['group'] as Map<String, dynamic>);
  final String id, status, reason;
  final DateTime? sentAt;
  final StudyGroup group;
}

class PendingRequest {
  PendingRequest.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      student = AppUser.fromJson(j['student'] as Map<String, dynamic>);
  final String id;
  final AppUser student;
}

class Conversation {
  Conversation.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      type = _s(j['type']),
      title = _s(j['title']),
      groupId = j['groupId'] as String?,
      lastMessageAt = _date(j['lastMessageAt']),
      lastMessagePreview = _s(j['lastMessagePreview']);
  final String id, type, title, lastMessagePreview;
  final String? groupId;
  final DateTime? lastMessageAt;
}

class Attachment {
  Attachment(this.kind, this.name, this.mimeType, this.size);
  final String kind; // IMAGE or FILE
  final String name, mimeType;
  final int size;
}

class ChatMessage {
  ChatMessage.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      senderId = _s(j['senderId']),
      senderName = _s(j['senderName']),
      text = _s(j['text']),
      attachment = j['attachment'] == null
          ? null
          : Attachment(
              _s(j['attachment']['kind']),
              _s(j['attachment']['name']),
              _s(j['attachment']['mimeType']),
              _i(j['attachment']['size']) ?? 0,
            ),
      createdAtRaw = _s(j['createdAt']),
      createdAt = _date(j['createdAt']) ?? DateTime.now();
  final String id, senderId, senderName, text, createdAtRaw;
  final Attachment? attachment;
  final DateTime createdAt;
}

class StudyDocument {
  StudyDocument.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      title = _s(j['title']),
      description = _s(j['description']),
      exam = _s(j['exam']),
      track = _s(j['track']),
      year = _s(j['year']),
      subject = _s(j['subject']),
      subjectName = _s(j['subjectName']),
      type = _s(j['type']),
      sessionYear = _i(j['sessionYear']),
      originalName = _s(j['originalName']),
      mimeType = _s(j['mimeType']),
      size = _i(j['size']) ?? 0,
      status = _s(j['status']),
      checkReasons = _list(j['check']?['reasons']),
      checkMethod = _s(j['check']?['method']),
      uploaderId = _s(j['uploader']?['id']),
      uploaderName = _s(j['uploader']?['fullName']),
      downloadCount = _i(j['downloadCount']) ?? 0,
      createdAt = _date(j['createdAt']);
  final String id,
      title,
      description,
      exam,
      track,
      year,
      subject,
      subjectName,
      type,
      originalName,
      mimeType,
      status,
      checkMethod,
      uploaderId,
      uploaderName;
  final int? sessionYear;
  final int size, downloadCount;
  final List<String> checkReasons;
  final DateTime? createdAt;
}

/// National exams → tracks → years and subjects, downloaded from the server.
class Catalog {
  Catalog.fromJson(Map<String, dynamic> j)
    : exams = (j['exams'] as List)
          .map((e) => ExamInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
      documentTypes = {
        for (final t in j['documentTypes'] as List) _s(t['id']): _s(t['name']),
      },
      groupSpecialties = _list(j['groupSpecialties']),
      groupLevels = _list(j['groupLevels']),
      groupSizes = (j['groupSizes'] as List? ?? [4, 8, 12])
          .map((e) => _i(e) ?? 4)
          .toList();
  final List<ExamInfo> exams;
  final Map<String, String> documentTypes;
  final List<String> groupSpecialties, groupLevels;
  final List<int> groupSizes;

  ExamInfo? exam(String? id) => exams.where((e) => e.id == id).firstOrNull;
}

class ExamInfo {
  ExamInfo.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      name = _s(j['name']),
      tracks = (j['tracks'] as List)
          .map((t) => TrackInfo.fromJson(t as Map<String, dynamic>))
          .toList();
  final String id, name;
  final List<TrackInfo> tracks;
  TrackInfo? track(String? id) => tracks.where((t) => t.id == id).firstOrNull;
}

class TrackInfo {
  TrackInfo.fromJson(Map<String, dynamic> j)
    : id = _s(j['id']),
      name = _s(j['name']),
      years = _list(j['years']),
      subjects = {
        for (final s in j['subjects'] as List) _s(s['id']): _s(s['name']),
      };
  final String id, name;
  final List<String> years;
  final Map<String, String> subjects;
}
