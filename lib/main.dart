import 'dart:io';

import 'package:beldex_wallet/src/stores/send/send_store.dart';
import 'package:beldex_wallet/src/util/network_provider.dart';
import 'package:beldex_wallet/src/wallet/beldex/transaction/transaction_priority.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:beldex_coin/wallet.dart' as beldex_wallet;
import 'package:beldex_wallet/router.dart' as beldexroute;
import 'l10n.dart';
import 'theme_changer.dart';
import 'themes.dart';
import 'package:beldex_wallet/src/domain/common/get_encryption_key.dart';
import 'package:beldex_wallet/src/domain/common/contact.dart';
import 'package:beldex_wallet/src/node/node.dart';
import 'package:beldex_wallet/src/wallet/wallet_info.dart';
import 'package:beldex_wallet/src/wallet/beldex/transaction/transaction_description.dart';
import 'package:beldex_wallet/src/reactions/set_reactions.dart';
import 'package:beldex_wallet/src/stores/login/login_store.dart';
import 'package:beldex_wallet/src/stores/balance/balance_store.dart';
import 'package:beldex_wallet/src/stores/sync/sync_store.dart';
import 'package:beldex_wallet/src/stores/wallet/wallet_store.dart';
import 'package:beldex_wallet/src/screens/root/root.dart';
import 'package:beldex_wallet/src/stores/authentication/authentication_store.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:beldex_wallet/src/stores/price/price_store.dart';
import 'package:beldex_wallet/src/domain/services/user_service.dart';
import 'package:beldex_wallet/src/domain/services/wallet_list_service.dart';
import 'package:beldex_wallet/src/domain/common/balance_display_mode.dart';
import 'package:beldex_wallet/src/domain/common/default_settings_migration.dart';
import 'package:beldex_wallet/src/domain/common/fiat_currency.dart';
import 'package:beldex_wallet/src/wallet/wallet_type.dart';
import 'package:beldex_wallet/src/domain/services/wallet_service.dart';
import 'package:beldex_wallet/src/stores/seed_language/seed_language_store.dart';
import 'package:beldex_wallet/src/screens/pin_code/bio_auth_provider.dart';
import 'package:upgrader/upgrader.dart';

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    final appDir = await getApplicationDocumentsDirectory();
    Hive.init(appDir.path);
    Hive.registerAdapter(ContactAdapter());
    Hive.registerAdapter(NodeAdapter());
    Hive.registerAdapter(TransactionDescriptionAdapter());
    Hive.registerAdapter(WalletInfoAdapter());
    Hive.registerAdapter(WalletTypeAdapter());

    final secureStorage = FlutterSecureStorage(
      aOptions: AndroidOptions(
        migrateOnAlgorithmChange: true,
        resetOnError: false,
      ),
    );
    final transactionDescriptionsBoxKey = await getEncryptionKey(
        secureStorage: secureStorage, forKey: 'transactionDescriptionsBoxKey');

    final contactsBoxKey = await getEncryptionKey(
      secureStorage: secureStorage,
      forKey: 'contactsBoxKey',
    );

    final nodesBoxKey = await getEncryptionKey(
      secureStorage: secureStorage,
      forKey: 'nodesBoxKey',
    );

    final walletInfoBoxKey = await getEncryptionKey(
      secureStorage: secureStorage,
      forKey: 'walletInfoBoxKey',
    );

    final sharedPreferences = await SharedPreferences.getInstance();

    final migrated =
        sharedPreferences.getBool('encrypted_hive_migration_v1') ?? false;

    final cleanupDone =
        sharedPreferences.getBool('encrypted_hive_cleanup_v1') ?? false;

    const walletCleanupVersion = 1;

    final cleanedVersion =
        sharedPreferences.getInt('wallet_cleanup_version') ?? 0;

    if (!migrated) {
      await migrateContactsBox(contactsBoxKey);
      await migrateNodesBox(nodesBoxKey);
      await migrateWalletInfoBox(walletInfoBoxKey);

      await sharedPreferences.setBool(
        'encrypted_hive_migration_v1',
        true,
      );
    }

    if (!cleanupDone) {
      final contactsDeleted = await deleteOldBox<Contact>(
        oldBoxName: Contact.boxName,
        newBoxName: Contact.boxNameV2,
        encryptionKey: contactsBoxKey,
        areEqual: (oldValue, newValue) {
          return oldValue.name == newValue.name &&
              oldValue.address == newValue.address &&
              oldValue.raw == newValue.raw;
        },
      );
      final nodesDeleted = await deleteOldBox<Node>(
        oldBoxName: Node.boxName,
        newBoxName: Node.boxNameV2,
        encryptionKey: nodesBoxKey,
        areEqual: (oldValue, newValue) {
          return oldValue.uri == newValue.uri &&
              oldValue.login == newValue.login &&
              oldValue.password == newValue.password;
        },
      );
      final walletsDeleted = await deleteOldBox<WalletInfo>(
        oldBoxName: WalletInfo.boxName,
        newBoxName: WalletInfo.boxNameV2,
        encryptionKey: walletInfoBoxKey,
        areEqual: (oldValue, newValue) {
          return oldValue.id == newValue.id &&
              oldValue.name == newValue.name &&
              oldValue.type == newValue.type &&
              oldValue.isRecovery == newValue.isRecovery &&
              oldValue.restoreHeight == newValue.restoreHeight &&
              oldValue.timestamp == newValue.timestamp &&
              oldValue.hasTestnet == newValue.hasTestnet;
        },
      );

      if (contactsDeleted && nodesDeleted && walletsDeleted) {
        await sharedPreferences.setBool(
          'encrypted_hive_cleanup_v1',
          true,
        );
      }
    }

    final contacts = await Hive.openBox<Contact>(
      Contact.boxNameV2,
      encryptionCipher: HiveAesCipher(contactsBoxKey),
    );
    final nodes = await Hive.openBox<Node>(
      Node.boxNameV2,
      encryptionCipher: HiveAesCipher(nodesBoxKey),
    );
    final transactionDescriptions = await Hive.openBox<TransactionDescription>(
        TransactionDescription.boxName,
        encryptionCipher: HiveAesCipher(transactionDescriptionsBoxKey));
    final walletInfoSource = await Hive.openBox<WalletInfo>(
      WalletInfo.boxNameV2,
      encryptionCipher: HiveAesCipher(walletInfoBoxKey),
    );

    final walletService = WalletService();
    final walletListService = WalletListService(
        secureStorage: secureStorage,
        walletInfoSource: walletInfoSource,
        walletService: walletService,
        sharedPreferences: sharedPreferences);

    if (cleanedVersion < walletCleanupVersion) {
      try {
        await walletListService.removeCorruptedWallets();
        await sharedPreferences.setInt(
          'wallet_cleanup_version',
          walletCleanupVersion,
        );
      } catch (e) {
        debugPrint("Wallet cleanup failed: $e");
      }
    }

    final userService = UserService(
        sharedPreferences: sharedPreferences,
        secureStorage: secureStorage,
        walletInfoSource: walletInfoSource);
    final authenticationStore = AuthenticationStore(userService: userService);

    await userService.migrateSecretsToV2();

    await initialSetup(
        sharedPreferences: sharedPreferences,
        walletListService: walletListService,
        nodes: nodes,
        authStore: authenticationStore,
        initialMigrationVersion: 2);

    final settingsStore = await SettingsStoreBase.load(
        nodes: nodes,
        sharedPreferences: sharedPreferences,
        initialFiatCurrency: FiatCurrency.usd,
        initialTransactionPriority: BeldexTransactionPriority.flash,
        initialBalanceDisplayMode: BalanceDisplayMode.fullBalance);
    final priceStore = PriceStore();
    final walletStore =
        WalletStore(walletService: walletService, settingsStore: settingsStore);
    final syncStore = SyncStore(walletService: walletService);
    final balanceStore = BalanceStore(
        walletService: walletService,
        settingsStore: settingsStore,
        priceStore: priceStore);
    final loginStore = LoginStore(
        sharedPreferences: sharedPreferences,
        walletsService: walletListService);
    final seedLanguageStore = SeedLanguageStore();
    final sendStore = SendStore(
      walletService: walletService,
      settingsStore: settingsStore,
      priceStore: priceStore,
    );

    setReactions(
        settingsStore: settingsStore,
        priceStore: priceStore,
        syncStore: syncStore,
        walletStore: walletStore,
        walletService: walletService,
        authenticationStore: authenticationStore,
        loginStore: loginStore,
        nodes: nodes,
        sharedPreferences: sharedPreferences);

    runApp(MultiProvider(providers: [
      Provider(create: (_) => sharedPreferences),
      Provider(create: (_) => walletService),
      Provider(create: (_) => walletListService),
      Provider(create: (_) => userService),
      Provider(create: (_) => settingsStore),
      Provider(create: (_) => priceStore),
      Provider(
        create: (_) => walletStore,
        dispose: (_, store) => store.dispose(),
      ),
      Provider(
        create: (_) => syncStore,
        dispose: (_, store) => store.dispose(),
      ),
      Provider(
        create: (_) => balanceStore,
        dispose: (_, store) => store.dispose(),
      ),
      Provider(create: (_) => authenticationStore),
      Provider(create: (_) => contacts),
      Provider(create: (_) => nodes),
      Provider(create: (_) => transactionDescriptions),
      Provider<Box<WalletInfo>>(
        create: (_) => walletInfoSource,
      ),
      Provider(create: (_) => seedLanguageStore),
      ChangeNotifierProvider(create: (_) => NetworkProvider()),
      Provider(create: (_) => sendStore),
      ChangeNotifierProvider(create: (_) => ButtonClickNotifier())
    ], child: BeldexWalletApp()));
  } catch (e) {
    runApp(MaterialApp(
        debugShowCheckedModeBanner: true,
        home: UpgradeAlert(
          showLater: false,
          showIgnore: false,
          dialogStyle: Platform.isIOS
              ? UpgradeDialogStyle.cupertino
              : UpgradeDialogStyle.material,
          child: Scaffold(
              body: Container(
                  margin:
                      EdgeInsetsDirectional.only(top: 50, start: 20, end: 20, bottom: 20),
                  child: Text(
                    'Error:--\n${e.toString()}',
                    style: TextStyle(
                        backgroundColor: Colors.transparent, fontSize: 22),
                  ))),
        )));
  }
}

Future<void> migrateContactsBox(List<int> encryptionKey) async {
  final oldBox = await Hive.openBox<Contact>(Contact.boxName);

  final newBox = await Hive.openBox<Contact>(
    Contact.boxNameV2,
    encryptionCipher: HiveAesCipher(encryptionKey),
  );

  for (final key in oldBox.keys) {
    if (!newBox.containsKey(key)) {
      final oldContact = oldBox.get(key);

      if (oldContact != null) {
        await newBox.put(
          key,
          Contact(
            name: oldContact.name,
            address: oldContact.address,
            raw: oldContact.raw,
          ),
        );
      }
    }
  }

  await newBox.flush();
  await oldBox.close();
  await newBox.close();
}

Future<void> migrateNodesBox(List<int> encryptionKey) async {
  final oldBox = await Hive.openBox<Node>(Node.boxName);

  final newBox = await Hive.openBox<Node>(
    Node.boxNameV2,
    encryptionCipher: HiveAesCipher(encryptionKey),
  );

  for (final key in oldBox.keys) {
    if (!newBox.containsKey(key)) {
      final oldNode = oldBox.get(key);

      if (oldNode != null) {
        await newBox.put(
          key,
          Node(
            uri: oldNode.uri,
            login: oldNode.login,
            password: oldNode.password,
          ),
        );
      }
    }
  }

  await newBox.flush();
  await oldBox.close();
  await newBox.close();
}

Future<void> migrateWalletInfoBox(List<int> encryptionKey) async {
  final oldBox = await Hive.openBox<WalletInfo>(WalletInfo.boxName);

  final newBox = await Hive.openBox<WalletInfo>(
    WalletInfo.boxNameV2,
    encryptionCipher: HiveAesCipher(encryptionKey),
  );

  for (final key in oldBox.keys) {
    if (!newBox.containsKey(key)) {
      final oldNode = oldBox.get(key);

      if (oldNode != null) {
        await newBox.put(
          key,
          WalletInfo(
              id: oldNode.id,
              name: oldNode.name,
              type: oldNode.type,
              isRecovery: oldNode.isRecovery,
              restoreHeight: oldNode.restoreHeight,
              timestamp: oldNode.timestamp,
              hasTestnet: oldNode.hasTestnet),
        );
      }
    }
  }

  await newBox.flush();
  await oldBox.close();
  await newBox.close();
}

Future<bool> deleteOldBox<T>({
  required String oldBoxName,
  required String newBoxName,
  required List<int> encryptionKey,
  required bool Function(T oldValue, T newValue) areEqual,
}) async {
  final oldBox = await Hive.openBox<T>(oldBoxName);

  final newBox = await Hive.openBox<T>(
    newBoxName,
    encryptionCipher: HiveAesCipher(encryptionKey),
  );

  bool shouldDelete = oldBox.isEmpty;

  if (!shouldDelete && oldBox.length == newBox.length) {
    shouldDelete = true;
    for (final key in oldBox.keys) {
      final oldValue = oldBox.get(key);
      final newValue = newBox.get(key);

      if (oldValue == null ||
          newValue == null ||
          !areEqual(oldValue, newValue)) {
        shouldDelete = false;
        break;
      }
    }
  }

  await oldBox.close();
  await newBox.close();

  if (shouldDelete) {
    await Hive.deleteBoxFromDisk(oldBoxName);
  }

  return shouldDelete;
}

Future<void> initialSetup(
    {required WalletListService walletListService,
    required SharedPreferences sharedPreferences,
    required Box<Node> nodes,
    required AuthenticationStore authStore,
    int initialMigrationVersion = 1,
    WalletType initialWalletType = WalletType.beldex}) async {
  await walletListService.changeWalletManger(walletType: initialWalletType);
  await defaultSettingsMigration(
      version: initialMigrationVersion,
      sharedPreferences: sharedPreferences,
      nodes: nodes);
  await authStore.started();
  beldex_wallet.onStartup();
}

class BeldexWalletApp extends StatefulWidget {
  BeldexWalletApp() {
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  }

  @override
  State<BeldexWalletApp> createState() => _BeldexWalletAppState();
}

class _BeldexWalletAppState extends State<BeldexWalletApp> {
  @override
  void initState() {
    super.initState();
    //checkVersion(context);
  }

  /*Future<void> checkVersion(BuildContext context) async {
    /// For example: You got status code of 412 from the
    /// response of HTTP request.
    /// Let's say the statusCode 412 requires you to force update
    final statusCode = 412;

    /// This could be kept in our local
    final localVersion = 9;

    /// This could get from the API
    final serverLatestVersion = 10;

    Future.delayed(Duration.zero, () {
      if (statusCode == 412) {
        NativeUpdater.displayUpdateAlert(
            context,
            forceUpdate: true,
            appStoreUrl: 'https://apps.apple.com/in/app/beldex-official-wallet/id1603063369',
            playStoreUrl: 'https://play.google.com/store/apps/details?id=io.beldex.wallet',
            iOSDescription: 'A new version of the Beldex wallet is available. Update to continue using it.',
            iOSUpdateButtonLabel: 'Upgrade',
            iOSCloseButtonLabel: 'Exit',
            iOSAlertTitle: 'Mandatory Update',
        );
      }*/ /* else if (serverLatestVersion > localVersion) {
        NativeUpdater.displayUpdateAlert(
          context,
          forceUpdate: true,
          appStoreUrl: 'https://apps.apple.com/in/app/beldex-official-wallet/id1603063369',
          playStoreUrl: 'https://play.google.com/store/apps/details?id=io.beldex.wallet',
          iOSDescription: 'Your App requires that you update to the latest version. You cannot use this app until it is updated.',
          iOSUpdateButtonLabel: 'Upgrade',
          iOSCloseButtonLabel: 'Exit',
        );*/ /*
    });
  }*/

  @override
  Widget build(BuildContext context) {
    final settingsStore = Provider.of<SettingsStore>(context);

    return ChangeNotifierProvider(
        create: (_) => ThemeChanger(
            settingsStore.isDarkTheme ? Themes.darkTheme : Themes.lightTheme),
        builder: (context, child) => ChangeNotifierProvider(
              create: (_) => LanguageNotifier(),
              builder: (context, child) => MaterialAppWithTheme(),
            ));
  }
}

/*class BeldexWalletApp extends StatelessWidget {
  BeldexWalletApp() {
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  }
  @override
  Widget build(BuildContext context) {
    final settingsStore = Provider.of<SettingsStore>(context);

    return ChangeNotifierProvider<ThemeChanger>(
        create: (_) => ThemeChanger(
            settingsStore.isDarkTheme ? Themes.darkTheme : Themes.lightTheme),
        child: ChangeNotifierProvider<Language>(
            create: (_) => Language(settingsStore.languageCode),
            child: MaterialAppWithTheme()));
  }
}*/

class MaterialAppWithTheme extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final sharedPreferences = Provider.of<SharedPreferences>(context);
    final walletService = Provider.of<WalletService>(context);
    final walletListService = Provider.of<WalletListService>(context);
    final userService = Provider.of<UserService>(context);
    final settingsStore = Provider.of<SettingsStore>(context);
    final priceStore = Provider.of<PriceStore>(context);
    final walletStore = Provider.of<WalletStore>(context);
    final syncStore = Provider.of<SyncStore>(context);
    final balanceStore = Provider.of<BalanceStore>(context);
    final theme = Provider.of<ThemeChanger>(context);
    context.watch<LanguageNotifier>();
    final contacts = Provider.of<Box<Contact>>(context);
    final nodes = Provider.of<Box<Node>>(context);
    final transactionDescriptions =
        Provider.of<Box<TransactionDescription>>(context);
    final walletInfoSource = Provider.of<Box<WalletInfo>>(context);

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarIconBrightness:
            settingsStore.isDarkTheme ? Brightness.light : Brightness.dark,
        systemNavigationBarIconBrightness:
            settingsStore.isDarkTheme ? Brightness.light : Brightness.dark,
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme.getTheme(),
      localeListResolutionCallback:
          (List<Locale>? userLocales, Iterable<Locale> supported) {
        for (var userLocale in userLocales ?? <Locale>[]) {
          for (var locale in supported) {
            if (locale.languageCode == userLocale.languageCode &&
                (locale.countryCode == null ||
                    locale.countryCode! == userLocale.countryCode)) {
              return userLocale;
            }
          }
        }
        return Locale('en');
      },
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      locale: Locale(settingsStore.languageOverride ?? 'en'),
      onGenerateRoute: (settings) => beldexroute.Router.generateRoute(
          sharedPreferences: sharedPreferences,
          walletListService: walletListService,
          walletService: walletService,
          userService: userService,
          settings: settings,
          priceStore: priceStore,
          walletStore: walletStore,
          syncStore: syncStore,
          balanceStore: balanceStore,
          settingsStore: settingsStore,
          contacts: contacts,
          nodes: nodes,
          transactionDescriptions: transactionDescriptions,
          walletInfoSource: walletInfoSource),
      home: UpgradeAlert(
          showLater: false,
          showIgnore: false,
          dialogStyle: Platform.isIOS
              ? UpgradeDialogStyle.cupertino
              : UpgradeDialogStyle.material,
          child: Root()),
    );
  }
}
