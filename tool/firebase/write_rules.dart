import 'dart:io';

import 'package:redmine_tracker/firebase/rules.dart';

/// Zapíše pre emulátor tie isté pravidlá, ktoré appka ponúka na skopírovanie.
void main() =>
    File.fromUri(Platform.script.resolve('database.rules.json'))
        .writeAsStringSync(databaseRules);
