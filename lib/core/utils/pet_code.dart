/// 展示编号：CB-001（由自增 id 格式化）
String formatPetCode(int id) => 'CB-${id.toString().padLeft(3, '0')}';
