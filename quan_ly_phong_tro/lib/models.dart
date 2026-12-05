import 'package:cloud_firestore/cloud_firestore.dart';

int _int(dynamic v) => (v as num?)?.toInt() ?? 0;
int? _intN(dynamic v) => (v as num?)?.toInt();
DateTime? _dt(dynamic v) => (v as Timestamp?)?.toDate();
Timestamp? _ts(DateTime? d) => d == null ? null : Timestamp.fromDate(d);

// ---------------- NHÀ / KHU ----------------
class Building {
  final String id, name, address;
  const Building({this.id = '', required this.name, this.address = ''});

  factory Building.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Building(id: d.id, name: m['name'] ?? '', address: m['address'] ?? '');
  }
  Map<String, dynamic> toMap() => {'name': name, 'address': address};
}

// ---------------- LOẠI PHÒNG THEO GIƯỜNG ----------------
class BedType {
  final String key, label, desc;
  final int capacity;
  const BedType(this.key, this.label, this.desc, this.capacity);
}

const bedTypes = <BedType>[
  BedType('single', 'Phòng đơn', '1 giường đơn', 1),
  BedType('double', 'Phòng đôi', '1 giường đôi', 2),
  BedType('twin', 'Phòng Twin', '2 giường đơn', 2),
  BedType('triple', 'Phòng Triple', '3 giường (đơn/đôi)', 3),
  BedType('family', 'Phòng Family', 'Phòng lớn cho gia đình', 6),
];

BedType bedTypeOf(String key) =>
    bedTypes.firstWhere((b) => b.key == key, orElse: () => bedTypes[1]);

// ---------------- BẢNG GIÁ ----------------
class Pricing {
  final int month, day, hourFirst, hourFirstCount, hourNext;
  const Pricing({
    required this.month,
    required this.day,
    required this.hourFirst,
    this.hourFirstCount = 2,
    required this.hourNext,
  });

  factory Pricing.fromMap(Map<String, dynamic> m, Pricing f) => Pricing(
        month: _intN(m['month']) ?? f.month,
        day: _intN(m['day']) ?? f.day,
        hourFirst: _intN(m['hourFirst']) ?? f.hourFirst,
        hourFirstCount: _intN(m['hourFirstCount']) ?? f.hourFirstCount,
        hourNext: _intN(m['hourNext']) ?? f.hourNext,
      );

  Map<String, dynamic> toMap() => {
        'month': month,
        'day': day,
        'hourFirst': hourFirst,
        'hourFirstCount': hourFirstCount,
        'hourNext': hourNext,
      };
}

const defaultPricing = <String, Pricing>{
  'single': Pricing(month: 1500000, day: 250000, hourFirst: 80000, hourNext: 20000),
  'double': Pricing(month: 2500000, day: 350000, hourFirst: 100000, hourNext: 25000),
  'twin': Pricing(month: 2700000, day: 380000, hourFirst: 110000, hourNext: 25000),
  'triple': Pricing(month: 3200000, day: 450000, hourFirst: 140000, hourNext: 30000),
  'family': Pricing(month: 4500000, day: 600000, hourFirst: 180000, hourNext: 40000),
};

// ---------------- PHÒNG ----------------
class Room {
  final String id, name, bedType, buildingId;
  final int floor;
  final String status; // 'empty' | 'occupied' | 'dirty'
  final String? currentStayId;
  final int? ovMonth, ovDay, ovHourFirst, ovHourNext;

  const Room({
    this.id = '',
    required this.name,
    required this.bedType,
    this.buildingId = '',
    this.floor = 1,
    this.status = 'empty',
    this.currentStayId,
    this.ovMonth,
    this.ovDay,
    this.ovHourFirst,
    this.ovHourNext,
  });

  bool get isFree => status == 'empty';
  bool get isOccupied => status == 'occupied';
  bool get isDirty => status == 'dirty';
  int get capacity => bedTypeOf(bedType).capacity;

  Pricing priceFrom(Pricing base) => Pricing(
        month: ovMonth ?? base.month,
        day: ovDay ?? base.day,
        hourFirst: ovHourFirst ?? base.hourFirst,
        hourFirstCount: base.hourFirstCount,
        hourNext: ovHourNext ?? base.hourNext,
      );

  factory Room.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Room(
      id: d.id,
      name: m['name'] ?? '',
      bedType: m['bedType'] ?? 'double',
      buildingId: m['buildingId'] ?? '',
      floor: _intN(m['floor']) ?? 1,
      status: m['status'] ?? 'empty',
      currentStayId: m['currentStayId'],
      ovMonth: _intN(m['ovMonth']),
      ovDay: _intN(m['ovDay']),
      ovHourFirst: _intN(m['ovHourFirst']),
      ovHourNext: _intN(m['ovHourNext']),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'bedType': bedType,
        'buildingId': buildingId,
        'floor': floor,
        'status': status,
        'currentStayId': currentStayId,
        'ovMonth': ovMonth,
        'ovDay': ovDay,
        'ovHourFirst': ovHourFirst,
        'ovHourNext': ovHourNext,
      };
}

// ---------------- KHÁCH (nằm trong lượt thuê) ----------------
class Guest {
  final String id, name, phone, idType, idNumber, address, nationality;
  final bool isRep; // người đại diện nhận hóa đơn
  final bool declared; // đã thông báo lưu trú / khai báo tạm trú
  final bool foreign; // khách nước ngoài
  final DateTime? visaExpiry;
  const Guest({
    required this.id,
    required this.name,
    required this.phone,
    this.idType = 'cccd',
    required this.idNumber,
    required this.address,
    this.isRep = false,
    this.declared = false,
    this.foreign = false,
    this.nationality = '',
    this.visaExpiry,
  });

  String get idLabel => idType == 'passport' ? 'Hộ chiếu' : 'CCCD';
  String get maskedId =>
      idNumber.length <= 4 ? idNumber : '••••${idNumber.substring(idNumber.length - 4)}';

  Guest copyWith({bool? isRep, bool? declared}) => Guest(
        id: id,
        name: name,
        phone: phone,
        idType: idType,
        idNumber: idNumber,
        address: address,
        isRep: isRep ?? this.isRep,
        declared: declared ?? this.declared,
        foreign: foreign,
        nationality: nationality,
        visaExpiry: visaExpiry,
      );

  factory Guest.fromMap(Map<String, dynamic> m) => Guest(
        id: m['id'] ?? '',
        name: m['name'] ?? '',
        phone: m['phone'] ?? '',
        idType: m['idType'] ?? 'cccd',
        idNumber: m['idNumber'] ?? '',
        address: m['address'] ?? '',
        isRep: m['isRep'] == true,
        declared: m['declared'] == true,
        foreign: m['foreign'] == true,
        nationality: m['nationality'] ?? '',
        visaExpiry: _dt(m['visaExpiry']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'idType': idType,
        'idNumber': idNumber,
        'address': address,
        'isRep': isRep,
        'declared': declared,
        'foreign': foreign,
        'nationality': nationality,
        'visaExpiry': _ts(visaExpiry),
      };
}

List<Guest> _guests(dynamic v) => ((v as List?) ?? [])
    .map((e) => Guest.fromMap(Map<String, dynamic>.from(e as Map)))
    .toList();

// ---------------- LƯỢT THUÊ (Stay) ----------------
class Stay {
  final String id, roomId, roomName, buildingId;
  final String rentalType; // 'monthly' | 'daily' | 'hourly'
  final String status; // 'active' | 'ended'
  final DateTime startAt;
  final DateTime? endAt, contractEnd;
  final List<Guest> guests;
  final String plates, handover; // biển số xe; tình trạng/tài sản bàn giao
  final int deposit, capacity, startElec, startWater;
  final Pricing price; // giá chốt lúc nhận phòng

  const Stay({
    this.id = '',
    required this.roomId,
    required this.roomName,
    this.buildingId = '',
    required this.rentalType,
    this.status = 'active',
    required this.startAt,
    this.endAt,
    this.contractEnd,
    required this.guests,
    this.plates = '',
    this.handover = '',
    this.deposit = 0,
    required this.capacity,
    this.startElec = 0,
    this.startWater = 0,
    required this.price,
  });

  bool get isActive => status == 'active';
  Guest? get rep {
    for (final g in guests) {
      if (g.isRep) return g;
    }
    return guests.isEmpty ? null : guests.first;
  }

  String get repName => rep?.name ?? '';
  int get undeclared => guests.where((g) => !g.declared).length;

  factory Stay.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    final cap = _int(m['capacity']);
    return Stay(
      id: d.id,
      roomId: m['roomId'] ?? '',
      roomName: m['roomName'] ?? '',
      buildingId: m['buildingId'] ?? '',
      rentalType: m['rentalType'] ?? 'monthly',
      status: m['status'] ?? 'active',
      startAt: _dt(m['startAt']) ?? DateTime.now(),
      endAt: _dt(m['endAt']),
      contractEnd: _dt(m['contractEnd']),
      guests: _guests(m['guests']),
      plates: m['plates'] ?? '',
      handover: m['handover'] ?? '',
      deposit: _int(m['deposit']),
      capacity: cap == 0 ? 2 : cap,
      startElec: _int(m['startElec']),
      startWater: _int(m['startWater']),
      price: Pricing.fromMap(
          Map<String, dynamic>.from((m['price'] as Map?) ?? {}), defaultPricing['double']!),
    );
  }

  Map<String, dynamic> toMap() => {
        'roomId': roomId,
        'roomName': roomName,
        'buildingId': buildingId,
        'rentalType': rentalType,
        'status': status,
        'startAt': _ts(startAt),
        'endAt': _ts(endAt),
        'contractEnd': _ts(contractEnd),
        'guests': guests.map((g) => g.toMap()).toList(),
        'plates': plates,
        'handover': handover,
        'deposit': deposit,
        'capacity': capacity,
        'startElec': startElec,
        'startWater': startWater,
        'price': price.toMap(),
      };
}

// ---------------- CÀI ĐẶT ĐIỆN NƯỚC + THANH TOÁN ----------------
class Rates {
  final int elec, water, service, dueDay;
  final int elecCap; // giá trần điện sinh hoạt (đ/kWh) do chủ trọ nhập để đối chiếu; 0 = chưa nhập
  final String bankBin, bankAcc, bankName;
  const Rates({
    this.elec = 3500,
    this.water = 15000,
    this.service = 100000,
    this.dueDay = 10,
    this.elecCap = 0,
    this.bankBin = '',
    this.bankAcc = '',
    this.bankName = '',
  });

  bool get hasBank => bankBin.isNotEmpty && bankAcc.isNotEmpty;
  bool get elecOverCap => elecCap > 0 && elec > elecCap;

  factory Rates.fromMap(Map<String, dynamic> m) => Rates(
        elec: _int(m['elec']),
        water: _int(m['water']),
        service: _int(m['service']),
        dueDay: _int(m['dueDay']) == 0 ? 10 : _int(m['dueDay']),
        elecCap: _int(m['elecCap']),
        bankBin: m['bankBin'] ?? '',
        bankAcc: m['bankAcc'] ?? '',
        bankName: m['bankName'] ?? '',
      );

  Map<String, dynamic> toMap() => {
        'elec': elec,
        'water': water,
        'service': service,
        'dueDay': dueDay,
        'elecCap': elecCap,
        'bankBin': bankBin,
        'bankAcc': bankAcc,
        'bankName': bankName,
      };
}

// ---------------- HÓA ĐƠN ----------------
class Invoice {
  final String id, kind, roomId, roomName, stayId, repName, rentalType, month, status, note, buildingId;
  final List<Guest> guests;
  final int roomPrice, elecOld, elecNew, waterOld, waterNew, elecRate, waterRate, serviceFee, total;
  final int evnElec; // tổng tiền điện trên hóa đơn EVN (0 = không nhập)
  final DateTime dueDate;
  final DateTime? paidDate, startAt, endAt;

  const Invoice({
    this.id = '',
    this.kind = 'monthly',
    required this.roomId,
    required this.roomName,
    this.buildingId = '',
    this.stayId = '',
    this.repName = '',
    this.rentalType = 'monthly',
    required this.month,
    this.status = 'unpaid',
    this.note = '',
    this.guests = const [],
    required this.roomPrice,
    this.elecOld = 0,
    this.elecNew = 0,
    this.waterOld = 0,
    this.waterNew = 0,
    this.elecRate = 0,
    this.waterRate = 0,
    this.serviceFee = 0,
    this.evnElec = 0,
    required this.total,
    required this.dueDate,
    this.paidDate,
    this.startAt,
    this.endAt,
  });

  bool get isStay => kind == 'stay';
  bool get isPaid => status == 'paid';
  bool get isOverdue => !isPaid && dueDate.isBefore(DateTime.now());
  String get monthLabel => '${month.substring(4)}/${month.substring(0, 4)}';
  int get elecAmount => (elecNew - elecOld) * elecRate;
  int get waterAmount => (waterNew - waterOld) * waterRate;

  factory Invoice.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Invoice(
      id: d.id,
      kind: m['kind'] ?? 'monthly',
      roomId: m['roomId'] ?? '',
      roomName: m['roomName'] ?? '',
      buildingId: m['buildingId'] ?? '',
      stayId: m['stayId'] ?? '',
      repName: m['repName'] ?? '',
      rentalType: m['rentalType'] ?? 'monthly',
      month: m['month'] ?? '000000',
      status: m['status'] ?? 'unpaid',
      note: m['note'] ?? '',
      guests: _guests(m['guests']),
      roomPrice: _int(m['roomPrice']),
      elecOld: _int(m['elecOld']),
      elecNew: _int(m['elecNew']),
      waterOld: _int(m['waterOld']),
      waterNew: _int(m['waterNew']),
      elecRate: _int(m['elecRate']),
      waterRate: _int(m['waterRate']),
      serviceFee: _int(m['serviceFee']),
      evnElec: _int(m['evnElec']),
      total: _int(m['total']),
      dueDate: _dt(m['dueDate']) ?? DateTime.now(),
      paidDate: _dt(m['paidDate']),
      startAt: _dt(m['startAt']),
      endAt: _dt(m['endAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'kind': kind,
        'roomId': roomId,
        'roomName': roomName,
        'buildingId': buildingId,
        'stayId': stayId,
        'repName': repName,
        'rentalType': rentalType,
        'month': month,
        'status': status,
        'note': note,
        'guests': guests.map((g) => g.toMap()).toList(),
        'roomPrice': roomPrice,
        'elecOld': elecOld,
        'elecNew': elecNew,
        'waterOld': waterOld,
        'waterNew': waterNew,
        'elecRate': elecRate,
        'waterRate': waterRate,
        'serviceFee': serviceFee,
        'evnElec': evnElec,
        'total': total,
        'dueDate': _ts(dueDate),
        'paidDate': _ts(paidDate),
        'startAt': _ts(startAt),
        'endAt': _ts(endAt),
      };
}

// ---------------- CHI PHÍ ----------------
class Expense {
  final String id, buildingId, category, note;
  final int amount;
  final DateTime date;
  const Expense({
    this.id = '',
    this.buildingId = '',
    required this.category,
    this.note = '',
    required this.amount,
    required this.date,
  });

  String get month =>
      '${date.year}${date.month.toString().padLeft(2, '0')}';

  factory Expense.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Expense(
      id: d.id,
      buildingId: m['buildingId'] ?? '',
      category: m['category'] ?? 'Khác',
      note: m['note'] ?? '',
      amount: _int(m['amount']),
      date: _dt(m['date']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'buildingId': buildingId,
        'category': category,
        'note': note,
        'amount': amount,
        'date': _ts(date),
      };
}

// ---------------- SỰ CỐ / BẢO TRÌ ----------------
class Issue {
  final String id, buildingId, roomId, roomName, title, detail;
  final String status; // 'open' | 'doing' | 'done'
  final int cost;
  final DateTime createdAt;
  const Issue({
    this.id = '',
    this.buildingId = '',
    required this.roomId,
    required this.roomName,
    required this.title,
    this.detail = '',
    this.status = 'open',
    this.cost = 0,
    required this.createdAt,
  });

  bool get isDone => status == 'done';

  factory Issue.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Issue(
      id: d.id,
      buildingId: m['buildingId'] ?? '',
      roomId: m['roomId'] ?? '',
      roomName: m['roomName'] ?? '',
      title: m['title'] ?? '',
      detail: m['detail'] ?? '',
      status: m['status'] ?? 'open',
      cost: _int(m['cost']),
      createdAt: _dt(m['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'buildingId': buildingId,
        'roomId': roomId,
        'roomName': roomName,
        'title': title,
        'detail': detail,
        'status': status,
        'cost': cost,
        'createdAt': _ts(createdAt),
      };
}
