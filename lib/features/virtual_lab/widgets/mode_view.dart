import 'package:flutter/widgets.dart';

import '../domain/experiment_mode.dart';
import '../engine/experiment_controller.dart';
import 'mode_help.dart';

abstract class ModeView {
  const ModeView();

  ExperimentMode get mode;

  double get canvasAspectRatio;

  HelpContent get help;

  Widget buildCanvas(BuildContext context, ExperimentController controller);

  Widget buildControls(BuildContext context, ExperimentController controller);

  Widget buildReadouts(BuildContext context, ExperimentController controller);
}
