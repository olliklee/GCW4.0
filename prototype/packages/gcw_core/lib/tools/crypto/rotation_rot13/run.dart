/// ROT-13: das Tool. `CodecTool` heißt: zwei Richtungen, der Kern wählt.
///
/// Was hier **nicht** steht: keine Prüfung, ob `input` ein Text ist – das hat
/// der Kern anhand der Feldart `TextFieldKind` schon getan (ADR-0042).
library;

import '../../../src/fields.dart';
import '../../../src/output.dart';
import '../../../src/result.dart';
import '../../../src/tool.dart';
import 'codec.dart';
import 'definition.dart';
import 'model.dart';

final class Rot13Tool extends CodecTool<Rot13Model> {
  const Rot13Tool();

  @override
  ToolDefinition get definition => rot13Definition;

  /// Geprüfte Werte → Modell. `values.text('input')` ist sicher ein `String`.
  @override
  Rot13Model create(FieldValues values) => Rot13Model(values.text('input'));

  @override
  Result<ToolOutput> encode(Rot13Model model) => encodeRot13(model);

  @override
  Result<ToolOutput> decode(Rot13Model model) => decodeRot13(model);
}

/// Die Naht zum Generator: genau diese Top-Level-Funktion sucht er (TOOL-038).
ToolEntry createEntry() => const ToolEntry(Rot13Tool());
