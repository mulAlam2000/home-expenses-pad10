class Expense {
  final int? id;
  final String itemName;
  final double price;
  final String category;
  final String? productImagePath;
  final String? receiptImagePath;
  final String createdAt;

  Expense({
    this.id,
    required this.itemName,
    required this.price,
    required this.category,
    this.productImagePath,
    this.receiptImagePath,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'item_name': itemName,
      'price': price,
      'category': category,
      'product_image_path': productImagePath,
      'receipt_image_path': receiptImagePath,
      'created_at': createdAt,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      itemName: map['item_name'] as String,
      price: (map['price'] as num).toDouble(),
      category: map['category'] as String,
      productImagePath: map['product_image_path'] as String?,
      receiptImagePath: map['receipt_image_path'] as String?,
      createdAt: map['created_at'] as String,
    );
  }
}
