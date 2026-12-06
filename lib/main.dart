import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'eats_auth.dart';
import 'features/buyer/cart/providers/cart_provider.dart';
import 'features/buyer/checkout/providers/checkout_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://xteigclclzjfprfnylml.supabase.co',
  );
  const key = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_a6j8H21KEZ3CV8vBhhZIKw_dpBNQeWL',
  );
  final redirectError = kIsWeb ? authRedirectError(Uri.base) : null;
  await Supabase.initialize(url: url, publishableKey: key);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => CheckoutProvider()),
      ],
      child: EatsAuthApp(redirectError: redirectError),
    ),
  );
}
