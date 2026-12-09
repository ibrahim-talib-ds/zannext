import '/flutter_flow/flutter_flow_util.dart';
import 'location_modal_widget.dart' show LocationModalWidget;
import 'package:flutter/material.dart';

class LocationModalModel extends FlutterFlowModel<LocationModalWidget> {
  String? selectedRegion;
  String? selectedDistrict;
  String? selectedWard;
  final TextEditingController shehiaController = TextEditingController();
  bool saving = false;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    shehiaController.dispose();
  }
}
