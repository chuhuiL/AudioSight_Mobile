abstract class HINTS {
  int sequenceNumber;
  String getType();

  HINTS({required this.sequenceNumber});
}

class HI extends HINTS {
  final typeName = "Head Impulse Test";

  HI({required super.sequenceNumber});

  @override
  String getType() {
    return typeName;
  }
}

class N extends HINTS {
  final typeName = "Nystagmus Detection";

  N({required super.sequenceNumber});

  @override
  String getType() {
    return typeName;
  }
}

class TS extends HINTS {
  final typeName = "Test of Skew";

  TS({required super.sequenceNumber});

  @override
  String getType() {
    return typeName;
  }
}

class DH extends HINTS {
  final typeName = "Dix-Hallpike";

  DH({required super.sequenceNumber});

  @override
  String getType() {
    return typeName;
  }
}
