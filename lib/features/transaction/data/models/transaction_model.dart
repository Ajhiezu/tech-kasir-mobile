class TransactionItemModel {
  final String id;
  final String transactionId;
  final String productId;
  final String productName;
  final double quantity;
  final String unitType; // 'pcs', '1kg', '0.5kg', '0.25kg'
  final double price;
  final double subtotal;

  const TransactionItemModel({
    required this.id,
    required this.transactionId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitType,
    required this.price,
    required this.subtotal,
  });

  factory TransactionItemModel.fromMap(Map<String, dynamic> map) =>
      TransactionItemModel(
        id: map['id'],
        transactionId: map['transaction_id'],
        productId: map['product_id'],
        productName: map['product_name'],
        quantity: (map['quantity'] as num).toDouble(),
        unitType: map['unit_type'],
        price: (map['price'] as num).toDouble(),
        subtotal: (map['subtotal'] as num).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'transaction_id': transactionId,
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'unit_type': unitType,
        'price': price,
        'subtotal': subtotal,
      };
}

class TransactionModel {
  final String id;
  final String? customerId;
  final String? customerName;
  final double total;
  final String paymentMethod; // 'cash', 'qris', 'debt'
  final double paidAmount;
  final double changeAmount;
  final String status; // 'completed', 'debt'
  final String? note;
  final DateTime createdAt;
  final List<TransactionItemModel> items;

  const TransactionModel({
    required this.id,
    this.customerId,
    this.customerName,
    required this.total,
    required this.paymentMethod,
    required this.paidAmount,
    required this.changeAmount,
    required this.status,
    this.note,
    required this.createdAt,
    this.items = const [],
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map,
      {List<TransactionItemModel> items = const []}) =>
      TransactionModel(
        id: map['id'],
        customerId: map['customer_id'],
        customerName: map['customer_name'],
        total: (map['total'] as num).toDouble(),
        paymentMethod: map['payment_method'],
        paidAmount: (map['paid_amount'] as num).toDouble(),
        changeAmount: (map['change_amount'] as num).toDouble(),
        status: map['status'],
        note: map['note'],
        createdAt: DateTime.parse(map['created_at']),
        items: items,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'customer_id': customerId,
        'total': total,
        'payment_method': paymentMethod,
        'paid_amount': paidAmount,
        'change_amount': changeAmount,
        'status': status,
        'note': note,
        'created_at': createdAt.toIso8601String(),
      };
}

class DebtModel {
  final String id;
  final String customerId;
  final String transactionId;
  final double amount;
  final double paidAmount;
  final String status; // 'unpaid', 'partial', 'paid'
  final DateTime createdAt;
  final DateTime? paidAt;

  const DebtModel({
    required this.id,
    required this.customerId,
    required this.transactionId,
    required this.amount,
    required this.paidAmount,
    required this.status,
    required this.createdAt,
    this.paidAt,
  });

  double get remaining => amount - paidAmount;

  factory DebtModel.fromMap(Map<String, dynamic> map) => DebtModel(
        id: map['id'],
        customerId: map['customer_id'],
        transactionId: map['transaction_id'],
        amount: (map['amount'] as num).toDouble(),
        paidAmount: (map['paid_amount'] as num).toDouble(),
        status: map['status'],
        createdAt: DateTime.parse(map['created_at']),
        paidAt: map['paid_at'] != null ? DateTime.parse(map['paid_at']) : null,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'customer_id': customerId,
        'transaction_id': transactionId,
        'amount': amount,
        'paid_amount': paidAmount,
        'status': status,
        'created_at': createdAt.toIso8601String(),
        'paid_at': paidAt?.toIso8601String(),
      };
}
