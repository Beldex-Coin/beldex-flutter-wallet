// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get unsupportedExchangePair => 'Unsupported exchange pair';

  @override
  String get account => 'Account';

  @override
  String get accountAlreadyExist => 'Account already exist';

  @override
  String get accountName => 'Account Name';

  @override
  String get accounts => 'Accounts';

  @override
  String get add => 'Add';

  @override
  String get addAccount => 'Add Account';

  @override
  String get addAddress => 'Add Address';

  @override
  String get addBns => 'Add BNS';

  @override
  String get addNode => 'Add Node';

  @override
  String get address_book => 'Address Book';

  @override
  String get addressShouldNotBeEmpty => 'Address should not be empty';

  @override
  String get addSubAddress => 'Add Sub Address';

  @override
  String get afterYourFirstTransactionnYouWillBeAbleToView => 'After your first transaction,\n you will be able to view it here.';

  @override
  String get alert => 'Alert';

  @override
  String get allowFaceIdAuthentication => 'Allow face id authentication';

  @override
  String get amount => 'Amount ';

  @override
  String get amountReceived => 'Amount Received';

  @override
  String get appstore => 'AppStore';

  @override
  String get apply => 'Apply';

  @override
  String get are_you_sure => 'Are you sure?';

  @override
  String get areYouSureYouWantToRemoveSelectedContact => 'Are you sure you want to remove selected contact?';

  @override
  String get auth_store_banned_for => 'Banned for ';

  @override
  String get auth_store_banned_minutes => ' minutes';

  @override
  String get auth_store_incorrect_password => 'Wrong PIN';

  @override
  String get authenticated => 'Authenticated';

  @override
  String get available_balance => 'Available Balance';

  @override
  String get availableBdx => 'Available BDX :';

  @override
  String get bdx => 'BDX';

  @override
  String get authentication_required => 'Authentication required';

  @override
  String get verify_identity => 'Verify identity';

  @override
  String get biometric_auth_reason => 'Scan your fingerprint to authenticate';

  @override
  String not_enough_money_to_transfer(Object amount, Object balance) {
    return 'Not enough money to transfer.\nAvailable balance: $balance BDX.\nAmount to send: $amount BDX.';
  }

  @override
  String get biometricFeatureCurrenlyDisabledkindlyEnableAllowBiometricAuthenticationFeatureInside => 'Biometric feature currently disabled.Kindly enable allow biometric authentication feature inside the app settings';

  @override
  String blockConfirmed(Object count) {
    return '$count Block';
  }

  @override
  String blockRemaining(Object status) {
    return '$status Block Remaining';
  }

  @override
  String blocksConfirmed(Object count) {
    return '$count Blocks';
  }

  @override
  String blocksRemaining(Object status) {
    return '$status Blocks Remaining';
  }

  @override
  String get bns => 'BNS';

  @override
  String get bnsAddRecord => 'Add Record';

  @override
  String get bnsBackupOwner => 'Backup Owner';

  @override
  String get bnsBchatId => 'BChat ID';

  @override
  String get bnsBelnetId => 'Belnet ID';

  @override
  String get bnsConfirmPurchase => 'Confirm Purchase';

  @override
  String bnsDecryptionFailure(Object bnsName) {
    return 'Failed to decrypt BNS Record for $bnsName';
  }

  @override
  String bnsDecryptionSuccess(Object bnsName) {
    return 'Successfully decrypted BNS Record for $bnsName';
  }

  @override
  String get bnsEncryptedBchatValue => 'Encrypted BChat Value';

  @override
  String get bnsEncryptedBelnetValue => 'Encrypted Belnet Value';

  @override
  String get bnsEncryptedEthValue => 'Encrypted ETH Value';

  @override
  String get bnsEncryptedWalletValue => 'Encrypted Wallet Value';

  @override
  String get bnsEnterValidWalletAddress => 'Enter a valid wallet address.';

  @override
  String get bnsEthAddress => 'ETH Address';

  @override
  String get bnsEthAddressDescription => 'Our eth address is compatible across all EVM chains';

  @override
  String get bnsExpirationHeight => 'Expiration Height';

  @override
  String get bnsFetchingRecords => 'Fetching BNS records from the network...';

  @override
  String get bnsInvalidBchatId => 'Invalid BChat ID';

  @override
  String get bnsInvalidBelnetId => 'Invalid Belnet ID';

  @override
  String get bnsInvalidEthAddress => 'Invalid ETH Address';

  @override
  String get bnsInvalidName => 'Invalid BNS Name';

  @override
  String get bnsInvalidOwnerAddress => 'Invalid Owner address.';

  @override
  String get bnsInvalidWalletAddress => 'Invalid wallet address. Leave blank if you want to use the current wallet as the BNS owner.';

  @override
  String get bnsNameHint => 'The name to purchase via Beldex Name Service';

  @override
  String get bnsNameIsTaken => 'BNS name is taken. Choose a different one.';

  @override
  String get bnsNewOwnerHint => 'Enter the wallet address of new owner';

  @override
  String get bnsNoteLabel => 'Note :';

  @override
  String get bnsOwnerAndBackupDifferent => 'Owner and backup address must be different.';

  @override
  String get bnsOwnerHint => 'The wallet address of the owner';

  @override
  String get bnsOwnerLabel => 'Owner';

  @override
  String get bnsOwnerOptional => 'Owner (optional)';

  @override
  String get bnsPleaseFillField => 'Please fill in this field';

  @override
  String get bnsPrice => 'Price';

  @override
  String get bnsPurchase => 'Purchase';

  @override
  String get bnsPurchaseDescription => 'Purchase or update an BNS record. If you purchase a name, it may take a minute or two for it to show up in the list';

  @override
  String get bnsPurchasedSuccessfully => 'BNS Purchased Successfully';

  @override
  String get bnsRecordNameHint => 'A BNS name that belongs to you';

  @override
  String get bnsRecordNotFound => 'The given BNS record doesn\'t exist or does not belong to this wallet.';

  @override
  String get bnsRecords => 'BNS Records';

  @override
  String get bnsRecordsDescription => 'Here you can find all the BNS Names owned by this wallet. Decrypting a record you own will return the name and value at the BNS record.';

  @override
  String get bnsRenewAction => 'Renew';

  @override
  String get bnsRenewal => 'BNS Renewal';

  @override
  String get bnsUpdate => 'BNS Update';

  @override
  String get bnsUpdateAction => 'Update';

  @override
  String get bnsUpdateHeight => 'Update Height';

  @override
  String get bnsUpdateNote => 'You can only update owner address or values at a time. If you want to update both, you can either update the value before ownership or after transferring ownership.';

  @override
  String get bnsUpdateOwner => 'Update Owner';

  @override
  String get bnsUpdateValues => 'Update Values';

  @override
  String get bnsYearFiveShort => '5 Yrs';

  @override
  String get bnsYearLabel => 'Year';

  @override
  String get bnsYearOneShort => '1 Yr';

  @override
  String get bnsYearTenShort => '10 Yrs';

  @override
  String get bnsYearTwoShort => '2 Yrs';

  @override
  String get bnsYouSave => 'You Save';

  @override
  String get buyBns => 'Buy BNS';

  @override
  String get cancel => 'Cancel';

  @override
  String change_current_node(Object node) {
    return 'Are you sure to change current node to $node?';
  }

  @override
  String get change_language => 'Change Language';

  @override
  String get changelog => 'Changelog';

  @override
  String get changeWallet => 'Change Wallet';

  @override
  String get chooseLanguage => 'Choose Language';

  @override
  String get chooseSeedLanguage => 'Choose Seed Language';

  @override
  String get clear => 'Clear';

  @override
  String get confirm_sending => 'Confirm sending';

  @override
  String get continue_text => 'Continue';

  @override
  String get copied => 'Copied';

  @override
  String get copyAndSaveTheSeedToContinue => 'Copy and save the seed to continue';

  @override
  String get copySeed => 'Copy Seed';

  @override
  String get create_new => 'Create New Wallet';

  @override
  String dangerzone_warning(Object app_store, Object item) {
    return 'NEVER input your Beldex wallet $item into any software or website other than the OFFICIAL Beldex wallets downloaded directly from the $app_store, the Beldex website, or the Beldex GitHub.\nAre you sure you want to access your wallet $item?';
  }

  @override
  String get date => 'Date';

  @override
  String get dateShouldNotBeEmpty => 'Date should not be empty';

  @override
  String get delete => 'Delete';

  @override
  String get doYouWantToChangeYournPrimaryAccount => 'Do you want to change your\n primary account?';

  @override
  String get doYouWantToExitTheWallet => 'Do you want to exit the wallet?';

  @override
  String get doYouWantToReconnectnTheWallet => 'Do you want to reconnect\n the wallet?';

  @override
  String get edit => 'Edit';

  @override
  String get enterAddress => 'Enter Address';

  @override
  String get enterAmount => 'Enter Amount';

  @override
  String get enterAValidName => 'Enter a valid name';

  @override
  String get enterAValidNameUpto15Characters => 'Enter a valid name upto 15 characters';

  @override
  String get enterAValidNameUpto20Characters => 'Enter a valid name upto 20 characters';

  @override
  String get enterAValidSubAddress => 'Enter a valid sub address';

  @override
  String get enterBdxToReceive => 'Enter BDX to Receive';

  @override
  String get enterBdxToSend => 'Enter BDX to send';

  @override
  String get enterName => 'Enter Name';

  @override
  String get enterPin => 'Enter PIN';

  @override
  String get enterValidHeightWithoutSpace => 'Enter valid height without space';

  @override
  String get enterValidNameUpto15Characters => 'Enter valid name upto 15 characters';

  @override
  String get enterWalletName => 'Enter Wallet Name';

  @override
  String get enterWalletName_ => 'Enter wallet name';

  @override
  String get enterYourPin => 'Enter Your PIN';

  @override
  String get error_text_address => 'Invalid BDX address';

  @override
  String get error_text_contact_name => 'Contact name can\'t contain ` , \' \" symbols and must be between 1 and 32 characters long';

  @override
  String get error_text_keys => 'Wallet keys can only contain 64 chars in hex';

  @override
  String get error_text_node_address => 'Please enter a iPv4 address';

  @override
  String get error_text_node_port => 'Node port can only contain numbers between 0 and 65535';

  @override
  String get exchange => 'Exchange';

  @override
  String get exchangeRate => 'Exchange Rate';

  @override
  String get expandDetails => 'Expand Details';

  @override
  String failed_authentication(Object state_error) {
    return 'Failed authentication. $state_error';
  }

  @override
  String get faq => 'FAQ';

  @override
  String get fee => 'Fee';

  @override
  String get filters => 'Filter By';

  @override
  String get fiveDecimals => '5 - Five (0.00000)';

  @override
  String get flashTransaction => 'Flash Transaction';

  @override
  String get floatingExchangeRate => 'Floating Exchange Rate';

  @override
  String get floatingRateDescription => 'The floating rate can change at any point due to market conditions, so you might receive more or less crypto than expected.';

  @override
  String get fromDate => 'From';

  @override
  String get fourDecimals => '4 - Four (0.0000)';

  @override
  String get full_balance => 'Full Balance';

  @override
  String get hidden_balance => 'Hidden Balance';

  @override
  String get howCanWenhelpYou => 'How can we\nhelp you?';

  @override
  String get incoming => 'Incoming';

  @override
  String get initiatingTransactionDescription => 'Please don\'t close this window or navigate to another app until the transaction gets initiated';

  @override
  String get initiatingTransactionTitle => 'Initiating Transaction..';

  @override
  String get labelName => 'Label name';

  @override
  String get legalDisclaimer => 'Legal Disclaimer';

  @override
  String get loadingTheWallet => 'Loading the wallet...';

  @override
  String get loadingTheWalletDescription => 'Please don\'t close this window or navigate to another app until we load the wallet';

  @override
  String get makeSureToBackupOfYournrecoverySeedWalletAddressnandPrivate => 'Make sure to take backup of your recovery Seed, wallet address and private keys';

  @override
  String get max => 'Max';

  @override
  String get maximumAmount => 'Maximum amount is ';

  @override
  String get minimumAmount => 'Minimum amount is ';

  @override
  String get myBns => 'My BNS';

  @override
  String get name => 'Name';

  @override
  String get nameShouldNotBeEmpty => 'Name should not be empty';

  @override
  String get network_fee => 'Network Fee';

  @override
  String get networkErrorCheckConnection => 'Network Error! Please check internet connection.';

  @override
  String never_give_your(Object item) {
    return 'Never Give your Beldex Wallet $item to Anyone!';
  }

  @override
  String neverInputYourBeldexWalletItemIntoAnySoftwareOr(Object appStore, Object item) {
    return 'Never input your Beldex wallet $item into any software or website other than the official Beldex wallets downloaded directly from the $appStore,the beldex website, or the beldex GitHub.';
  }

  @override
  String get neverShareYourSeedToAnyoneCheckYourSurroundingsTo => 'Never share your seed to anyone! Check your surroundings to ensure no one is overlooking';

  @override
  String get new_subaddress_create => 'Create';

  @override
  String get new_wallet => 'New Wallet';

  @override
  String get no => 'No';

  @override
  String get noAddressesInBook => 'No addresses in book';

  @override
  String get node_address => 'Node Address';

  @override
  String get node_port => 'Node Port';

  @override
  String get node_reset_settings_title => 'Reset settings';

  @override
  String get nodeAlreadyExists => 'This node already exists';

  @override
  String get nodeNameOptional => 'Node Name (optional)';

  @override
  String get nodes => 'Nodes';

  @override
  String get nodes_list_reset_to_default_message => 'Are you sure that you want to reset settings to default?';

  @override
  String get noInternet => 'No Internet!';

  @override
  String get noInternetMessage => 'Please check your internet Connection\nand try again.';

  @override
  String get note => 'Note :';

  @override
  String get noTransactionsMessage => 'There are no Transactions or\nexchanges made to show..';

  @override
  String get noTransactionsYet => 'No Transactions Yet!';

  @override
  String get ok => 'Ok';

  @override
  String get outgoing => 'Outgoing';

  @override
  String get passwordOptional => 'Password (optional)';

  @override
  String get paste => 'Paste';

  @override
  String get pin_is_incorrect => 'PIN is incorrect';

  @override
  String get playStore => 'Play Store';

  @override
  String get please_try_to_connect_to_another_node => 'Please try to connect to another node';

  @override
  String get pleaseEnterAAmount => 'Please enter a amount';

  @override
  String get pleaseEnterABdxAddress => 'Please enter a bdx address';

  @override
  String get pleaseEnterAValidAmount => 'Please enter a valid amount';

  @override
  String get pleaseEnterAValidSeed => 'Please enter a valid seed';

  @override
  String get re_enter_your_pin => 'Re-Enter your PIN';

  @override
  String get receive => 'Receive';

  @override
  String get receiver => 'Receiver';

  @override
  String get reconnect => 'Reconnect';

  @override
  String get reconnectWallet => 'Reconnect Wallet';

  @override
  String get recoverySeed => 'Recovery Seed';

  @override
  String get recoverySeedkey => 'Recovery Seed/Key';

  @override
  String get removeContact => 'Remove Contact';

  @override
  String get removeWallet => 'Remove Wallet';

  @override
  String get rescan => 'Rescan';

  @override
  String get rescanWallet => 'Rescan Wallet';

  @override
  String get reset => 'Reset';

  @override
  String get restore_address => 'Address';

  @override
  String get restore_description_from_keys => 'Use the generated keystrokes saved from private keys to Restore your Wallet ';

  @override
  String get restore_description_from_seed => 'Use the 25-word Mnemonic Key or Seed Phrase to Restore your Wallet.';

  @override
  String get restore_description_from_seed_keys => 'Get back your wallet from seed/keys that you\'ve saved to secure place';

  @override
  String get restore_from_seed_placeholder => 'Please enter or paste your seed here';

  @override
  String get restore_next => 'Next';

  @override
  String get restore_recover => 'Restore';

  @override
  String get restore_restore_wallet => 'Restore Wallet';

  @override
  String get restore_title_from_keys => 'Restore from Keys';

  @override
  String get restore_title_from_seed => 'Restore from Seed';

  @override
  String get restore_title_from_seed_keys => 'Restore from seed/keys';

  @override
  String get restore_wallet => 'Use Existing Wallet';

  @override
  String get restoredViaKeys => 'You restored via keys';

  @override
  String get save => 'Save';

  @override
  String get searchCoins => 'Search Coins';

  @override
  String get searchCurrency => 'Search Currency';

  @override
  String get seed_title => 'Seed';

  @override
  String get seedKeys => 'Seed & Keys';

  @override
  String get selectAnOptionBelowToCreateOrnRecoverExistingWallet => 'Select an option below to create or\n recover existing wallet';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get send => 'Send';

  @override
  String get send_beldex_address => 'Beldex address or BNS name';

  @override
  String get send_estimated_fee => 'Estimated Fee:';

  @override
  String send_priority(Object transactionPriority) {
    return '$transactionPriority priority is set as the default fee.\nGo to setting to change the transaction priority.';
  }

  @override
  String get sent => 'Sent';

  @override
  String get service_fee => 'Service Fee 0.25%';

  @override
  String get settings_allow_biometric_authentication => 'Allow biometric authentication';

  @override
  String get settings_balance_detail => 'Decimals';

  @override
  String get settings_change_pin => 'Change PIN';

  @override
  String get settings_currency => 'Currency';

  @override
  String get settings_current_node => 'Current node';

  @override
  String get settings_dark_mode => 'Dark mode';

  @override
  String get settings_display_balance_as => 'Display Balance As';

  @override
  String get settings_enable_fiat_currency => 'Enable Fiat Currency conversion';

  @override
  String get settings_fee_priority => 'Fee Priority';

  @override
  String get settings_personal => 'Personal';

  @override
  String get settings_save_recipient_address => 'Save recipient address';

  @override
  String get settings_support => 'Support';

  @override
  String get settings_terms_and_conditions => 'Terms & Conditions';

  @override
  String get settings_title => 'Settings';

  @override
  String get setup_pin => 'Setup PIN';

  @override
  String get setup_successful => 'Your PIN has been set up \nsuccessfully!';

  @override
  String get shareQr => 'Share QR';

  @override
  String get show_keys => 'Show keys';

  @override
  String get show_seed => 'Show Seed';

  @override
  String get spend_key_private => 'Spend key (private)';

  @override
  String get spend_key_public => 'Spend key (public)';

  @override
  String get status => 'Status: ';

  @override
  String get subAddress => 'Sub Address';

  @override
  String get subaddressAlreadyExist => 'Subaddress already exist';

  @override
  String get swap => 'Swap';

  @override
  String get swap_amount_from => 'Amount from';

  @override
  String get swap_amount_sent => 'Amount Sent';

  @override
  String get swap_amount_to => 'Amount to';

  @override
  String get swap_and => ' and ';

  @override
  String get swap_checkout => 'Checkout';

  @override
  String get swap_completed => 'Completed';

  @override
  String get swap_confirm_and_make_payment => 'Confirm & Make Payment';

  @override
  String swap_correct_chain_address(Object blockchain) {
    return 'Please make sure to enter the correct address for the selected chain - $blockchain. Otherwise you will lose your funds.';
  }

  @override
  String swap_enter_recipient_address(Object currency) {
    return 'Enter your $currency recipient address';
  }

  @override
  String get swap_exchange_rate => 'Exchange rate';

  @override
  String get swap_failed => 'Failed';

  @override
  String get swap_funds_not_received => 'The funds were not received within 3 hours. Please check the rates and create a new transaction';

  @override
  String get swap_i_agree_with => 'I agree with ';

  @override
  String get swap_input_hash => 'Input Hash';

  @override
  String get swap_input_output_hash => 'Input/Output Hash';

  @override
  String get swap_network_fee => 'Network fee';

  @override
  String get swap_network_label => 'NETWORK: ';

  @override
  String get swap_new_transaction => 'New Transaction';

  @override
  String get swap_open_history => 'Open History';

  @override
  String get swap_output_hash => 'Output Hash';

  @override
  String get swap_privacy_policy => 'Privacy Policy';

  @override
  String get swap_received_time => 'Received Time';

  @override
  String get swap_send_funds_notice => 'You Have 3 Hours to send funds otherwise the transaction will be cancelled automatically.\n\nThe exchange will be initiated once the funds are received.';

  @override
  String get swap_send_funds_to_address_below => 'Send funds to the address below';

  @override
  String get swap_service_fee => 'Service fee 0.25%';

  @override
  String get swap_start_over => 'Start Over';

  @override
  String get swap_terms_of_use => 'Terms of Use';

  @override
  String swap_time_left_to_send(Object amount, Object currency) {
    return 'Time left to send $amount $currency';
  }

  @override
  String swap_time_remaining(Object value) {
    return 'Time Remaining : $value';
  }

  @override
  String get swap_transaction_preview => 'Transaction Preview';

  @override
  String get swap_you_get => 'You Get';

  @override
  String get swapNotAvailable => ' Swap is not available\nat the moment';

  @override
  String get sync_status_connecting => 'CONNECTING';

  @override
  String get sync_status_failed_connect => 'FAILED CONNECT TO THE NODE';

  @override
  String get sync_status_starting_sync => 'STARTING SYNC';

  @override
  String get sync_status_synchronized => 'SYNCHRONIZED';

  @override
  String get sync_status_synchronizing => 'SYNCHRONIZING';

  @override
  String get test => 'Test';

  @override
  String get testResult => 'Test Result:';

  @override
  String get theAddressAlreadyExist => 'The Address already Exist';

  @override
  String get thisNameAlreadyExist => 'This Name already Exist';

  @override
  String get transaction_details_amount => 'Amount';

  @override
  String get transaction_details_height => 'Height';

  @override
  String get transaction_details_recipient_address => 'Recipient Address';

  @override
  String get transaction_details_transaction_id => 'Transaction ID';

  @override
  String get transaction_priority_blink => 'Flash';

  @override
  String get transaction_priority_slow => 'Slow';

  @override
  String get transactionInitiatedSuccessfully => 'Transaction initiated successfully';

  @override
  String get transactions => 'Transactions';

  @override
  String get transactions_by_date => 'Transactions by Date';

  @override
  String get transferYourBdxMoreFasternWithFlashTransaction => 'Transfer your BDX more faster with\n Flash Transaction!';

  @override
  String get tryAgain => 'Please try again after some times.';

  @override
  String get twoDecimals => '2 - Two (0.00)';

  @override
  String get usePattern => 'USE PATTERN';

  @override
  String get userNameOptional => 'User Name (optional)';

  @override
  String version(Object currentVersion) {
    return 'Version $currentVersion';
  }

  @override
  String get view => 'View';

  @override
  String get view_key_private => 'View key (private)';

  @override
  String get view_key_public => 'View key (public)';

  @override
  String get wallet => 'Wallet';

  @override
  String get wallet_keys => 'Wallet keys';

  @override
  String wallet_list_failed_to_load(Object error, Object wallet_name) {
    return 'Failed to load $wallet_name wallet. $error';
  }

  @override
  String wallet_list_failed_to_remove(Object error, Object wallet_name) {
    return 'Failed to remove $wallet_name wallet. $error';
  }

  @override
  String get wallet_list_load_wallet => 'Load wallet';

  @override
  String wallet_list_loading_wallet(Object wallet_name) {
    return 'Loading $wallet_name wallet';
  }

  @override
  String wallet_list_removing_wallet(Object wallet_name) {
    return 'Removing $wallet_name wallet';
  }

  @override
  String get wallet_list_title => 'Beldex Wallet';

  @override
  String get wallet_name => 'Wallet Name';

  @override
  String get wallet_restoration_store_incorrect_seed_length => 'Incorrect seed length';

  @override
  String get walletAddress => 'Wallet Address';

  @override
  String walletAlreadyExists(Object name) {
    return 'Wallet with name $name is already exist!';
  }

  @override
  String get walletRestore => 'Wallet Restore';

  @override
  String get wallets => 'Wallets';

  @override
  String get walletSettings => 'Wallet Settings';

  @override
  String get welcomeToBeldexWallet => 'Welcome to Beldex Wallet :)';

  @override
  String get widgets_restore_from_blockheight => 'Restore from Blockheight';

  @override
  String get widgets_restore_from_date => 'Restore from Date';

  @override
  String get yes => 'Yes';

  @override
  String get yes_im_sure => 'Yes, I\'m sure!';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get youAreAboutToDeletenYourWallet => 'You are about to delete your wallet!';

  @override
  String get youCantViewTheSeedBecauseYouveRestoredUsingKeys => 'You can\'t view the seed because you\'ve restored using keys';

  @override
  String get youGet => 'You get';

  @override
  String get youSend => 'You send';

  @override
  String get zeroDecimal => '0 - Zero (000)';

  @override
  String changePinLength(Object value) {
    return 'Switch to $value-digit PIN';
  }

  @override
  String get pleaseEnterAValidHeight => 'Please enter a valid Height';

  @override
  String get invalidAddress => 'Invalid address';

  @override
  String get invalidDestinationAddress => 'Invalid Destination address';

  @override
  String get exchangePair => 'Exchange Pair';

  @override
  String get payment => 'Payment';

  @override
  String get bnsConfirmUpdate => 'Confirm Update';

  @override
  String get bnsRenewedSuccessfully => 'BNS Renewed Successfully';

  @override
  String get bnsSameBchatId => 'same Bchat id';

  @override
  String get bnsSameBelnetId => 'same Belnet id';

  @override
  String get bnsSameEthAddress => 'same ETH Address';

  @override
  String get bnsSameOwnerAddress => 'same owner address';

  @override
  String get bnsSameWalletAddress => 'same wallet address';

  @override
  String get bnsUpdatedSuccessfully => 'BNS Updated Successfully';

  @override
  String get bnsWaitForFetch => 'Please wait until we fetch the BNS record from Network';

  @override
  String get bnsYearFive => '5 Years';

  @override
  String get bnsYearOne => '1 Year';

  @override
  String get bnsYearTen => '10 Years';

  @override
  String get bnsYearTwo => '2 Years';

  @override
  String body_confirm_unlock_stake(Object masterNodeKey) {
    return 'Do you really want to unlock your stake from $masterNodeKey?';
  }

  @override
  String get checking => 'Checking...';

  @override
  String get checkingNodeConnection => 'Checking node connection...';

  @override
  String commit_transaction_amount_fee(Object amount, Object fee) {
    return 'Commit transaction\nAmount: $amount\nFee: $fee';
  }

  @override
  String get committingTheTransaction => 'Committing the Transaction';

  @override
  String get confirmYourScreenLockPinpatternAndPassword => 'Confirm your screen lock PIN,Pattern and password';

  @override
  String get connectionFailed => 'Connection Failed';

  @override
  String get do_you_want_to_exit_an_app => 'Do you want to exit an App';

  @override
  String get enterAValidAddress => 'Enter a valid address';

  @override
  String get error => 'Error';

  @override
  String get error_text_beldex => 'Beldex value can\'t exceed available balance.\nThe number of fraction digits must be less or equal to 9';

  @override
  String get error_text_fiat => 'Value of amount can\'t exceed available balance.\nThe number of fraction digits must be less or equal to 2';

  @override
  String get error_text_service_node => 'A Master Node key can only contain 64 chars in hex';

  @override
  String get exchangeAmount => 'Exchange Amount';

  @override
  String get failedToGetOutputDistribution => 'Failed to get output distribution';

  @override
  String flashTransactionPriority(Object transactionPriority) {
    return 'Flash transaction are instant transactions.\n$transactionPriority priority is set as a default fee.';
  }

  @override
  String get important => 'IMPORTANT';

  @override
  String get keys_title => 'Keys';

  @override
  String get noPendingTransaction => 'No pending transaction';

  @override
  String get nothing_staked => 'Nothing staked yet';

  @override
  String openalias_alert_content(Object recipient_name) {
    return 'You will be sending funds to\n$recipient_name';
  }

  @override
  String get openalias_alert_title => 'Beldex Recipient Detected';

  @override
  String get pending => '(pending)';

  @override
  String get please_select => 'Please select:';

  @override
  String get pleaseAddAMainnetNode => 'Please add a mainnet node';

  @override
  String get received => 'Received';

  @override
  String get reconnect_alert_text => 'Are you sure to reconnect?';

  @override
  String get reconnection => 'Reconnection';

  @override
  String get remove_node => 'Remove node';

  @override
  String get remove_node_message => 'Are you sure that you want to remove selected node?';

  @override
  String get rename => 'Rename';

  @override
  String router_no_route(Object name) {
    return 'No route defined for $name';
  }

  @override
  String get seed_share => 'Share seed';

  @override
  String get send_your_wallet => 'Your wallet';

  @override
  String get sending => 'Sending';

  @override
  String get service_node_key => 'Master Node Key';

  @override
  String get settings_none => 'None';

  @override
  String get stake_beldex => 'Stake Beldex';

  @override
  String get stake_more => 'Stake more';

  @override
  String get start_staking => 'Start staking';

  @override
  String get subaddress_title => 'Subaddress list';

  @override
  String get subAddresses => 'Sub Addresses';

  @override
  String get success => 'Success';

  @override
  String get swap_confirmations => 'Confirmations';

  @override
  String get swap_confirmed => 'Confirmed';

  @override
  String swap_confirmed_in_blockchain(Object currencyFrom, Object currencyTo) {
    return 'Once $currencyFrom is confirmed in the blockchain, we\'ll start exchanging it to $currencyTo';
  }

  @override
  String get swap_confirming_in_progress => 'Confirming in progress';

  @override
  String swap_done_exchanging(Object currencyFrom, Object currencyTo) {
    return 'Done Exchanging $currencyFrom to $currencyTo';
  }

  @override
  String swap_enter_extra_id(Object extraIdName) {
    return 'Enter $extraIdName';
  }

  @override
  String swap_enter_refund_address(Object currency) {
    return 'Enter your $currency refund address';
  }

  @override
  String get swap_estimated_time => 'Estimated Time';

  @override
  String get swap_estimated_time_value => '5-30 mins';

  @override
  String swap_exchange_address(Object currency, Object exchangeName) {
    return '$exchangeName address ($currency)';
  }

  @override
  String get swap_exchanging => 'Exchanging';

  @override
  String swap_exchanging_currency(Object currencyFrom, Object currencyTo) {
    return 'Exchanging $currencyFrom to $currencyTo';
  }

  @override
  String get swap_expired => 'Expired';

  @override
  String swap_extra_id_info(Object currency, Object extraIdName) {
    return 'Please specify the $extraIdName for your $currency receiving address if your wallet provides it. Your transaction will not go through if you omit it. If your wallet doesn’t require a $extraIdName, remove the tick.';
  }

  @override
  String get swap_funds_sent_to_wallet => 'Funds send to your wallet';

  @override
  String get swap_history => 'history';

  @override
  String get swap_maximum_amount_changed => 'The maximum amount value has changed, The new value is ';

  @override
  String get swap_minimum_amount_changed => 'The minimum amount value has changed, The new value is ';

  @override
  String swap_my_wallet_requires_extra_id(Object extraIdName) {
    return 'My wallet requires $extraIdName';
  }

  @override
  String get swap_overdue => 'Overdue';

  @override
  String swap_please_enter_extra_id(Object extraIdName) {
    return 'Please enter $extraIdName';
  }

  @override
  String get swap_process_wait => 'The process will take a few minutes. please wait.';

  @override
  String swap_recipient_address_with_currency(Object currency) {
    return 'Recipient address ($currency)';
  }

  @override
  String get swap_refund_address => 'Refund Address';

  @override
  String get swap_refund_wallet_address => 'Refund wallet Address';

  @override
  String get swap_see_input_hash_in_explorer => 'See input hash in explorer';

  @override
  String get swap_sending_funds_to_wallet => 'Sending funds to your wallet';

  @override
  String get swap_status_new => 'New';

  @override
  String get swap_status_waiting => 'Waiting';

  @override
  String get swap_status_confirming => 'Confirming';

  @override
  String get swap_status_refunded => 'Refunded';

  @override
  String get swap_you_can_initiate_new_transaction => 'You can initiate a new transaction. You can always check the status of this transaction in transaction ';

  @override
  String get swap_you_dont_have_to_wait_here => 'You don’t have to wait here';

  @override
  String get swap_you_sent => 'You sent';

  @override
  String get swapTransactionReport => 'Beldex_wallet_swap_transaction_report';

  @override
  String get sync_status_connected => 'CONNECTED';

  @override
  String get sync_status_not_connected => 'NOT CONNECTED';

  @override
  String get syncInfo => 'Sync info';

  @override
  String get title_confirm_unlock_stake => 'Unlock Stake';

  @override
  String get title_new_stake => 'New Stake';

  @override
  String get title_stakes => 'Stakes';

  @override
  String get toDate => 'To';

  @override
  String get today => 'Today';

  @override
  String get touchTheFingerprintSensor => 'Touch the Fingerprint sensor';

  @override
  String transaction_details_copied(Object title) {
    return '$title copied to Clipboard';
  }

  @override
  String get transaction_details_payment_id => 'Payment ID';

  @override
  String get transaction_details_title => 'Transaction Details';

  @override
  String get transaction_sent => 'Transaction sent!';

  @override
  String get transactionReport => 'Transaction Report';

  @override
  String get unable_unlock_stake => 'Unable to unlock stake';

  @override
  String get unlock_stake_requested => 'Stake unlock requested';

  @override
  String get unlockBeldexWallet => 'Unlock Beldex Wallet';

  @override
  String get wallet_menu => 'Menu';

  @override
  String get your_contributions => 'Your Contributions';

  @override
  String get order_creation_failed_error_message => 'Order creation failed';

  @override
  String get flash_on => 'Flash On';

  @override
  String get flash_off => 'Flash Off';

  @override
  String get address_copied => 'Address Copied';

  @override
  String get reconnect_wallet_title => 'Reconnect Wallet?';

  @override
  String get check_your_keys => 'Check your keys';

  @override
  String get seed_text_invalid => 'The entered text is invalid.';

  @override
  String get seed_language_chinese => 'Chinese (simplified)';

  @override
  String get seed_language_dutch => 'Dutch';

  @override
  String get seed_language_english => 'English';

  @override
  String get seed_language_french => 'French';

  @override
  String get seed_language_german => 'German';

  @override
  String get seed_language_italian => 'Italian';

  @override
  String get seed_language_japanese => 'Japanese';

  @override
  String get seed_language_portuguese => 'Portuguese';

  @override
  String get seed_language_russian => 'Russian';

  @override
  String get seed_language_spanish => 'Spanish';

  @override
  String get swap_status_verifying => 'Verifying';

  @override
  String swap_refund_required(String partner) {
    return '$partner needs a refund address for this exchange.';
  }

  @override
  String get swap_offer_changed => 'The offer has changed';

  @override
  String swap_offer_changed_body(String partner, String amount) {
    return 'The best offer is now $partner: about $amount. Use it, then confirm again?';
  }

  @override
  String get swap_use_new_offer => 'Use new offer';

  @override
  String get swap_no_offers => 'No offers are available for this pair right now.';

  @override
  String get swap_fixed_rate => 'Fixed Exchange Rate';

  @override
  String get swap_fixed_rate_description => 'The fixed rate is locked for a short time, so you receive the amount shown.';

  @override
  String get swap_view_offers => 'View offers';

  @override
  String get swap_quick_exchange => 'Quick exchange';

  @override
  String get swap_view_offers_caption => 'View offers compares live rates from every partner exchange. Quick exchange picks the best offer for you.';

  @override
  String get swap_rates_by => 'Rates by SwapSpace';

  @override
  String get swap_about_rates => 'SwapSpace collects offers from partner exchanges. The exchange you choose carries out your swap under its own terms and may ask for identity checks.';

  @override
  String get swap_choose_offer => 'Choose an offer';

  @override
  String swap_refresh_in(String seconds) {
    return 'Refresh in $seconds s';
  }

  @override
  String swap_refresh_seconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get swap_you_get_best => 'You get (best)';

  @override
  String get swap_all => 'All';

  @override
  String get swap_float => 'Float';

  @override
  String get swap_fixed => 'Fixed';

  @override
  String swap_offer_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offers',
      one: '1 offer',
    );
    return '$_temp0';
  }

  @override
  String get swap_best_rate_first => 'Best rate first';

  @override
  String swap_float_offer_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count floating rate offers',
      one: '1 floating rate offer',
    );
    return '$_temp0';
  }

  @override
  String swap_fixed_offer_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fixed rate offers',
      one: '1 fixed rate offer',
    );
    return '$_temp0';
  }

  @override
  String get swap_you_get_best_fixed => 'You get (best fixed)';

  @override
  String get swap_float_rate_note => 'Floating rate: the final amount can change with the market until the swap completes.';

  @override
  String get swap_fixed_rate_note => 'Fixed rate: you receive the exact amount shown once you continue.';

  @override
  String get swap_top_rate => 'Top rate';

  @override
  String get swap_fastest => 'Fastest';

  @override
  String swap_eta(String duration) {
    return 'ETA $duration min';
  }

  @override
  String swap_kyc(String level) {
    return 'KYC $level';
  }

  @override
  String swap_min_amount_offer(String amount) {
    return 'Min $amount';
  }

  @override
  String swap_max_amount_offer(String amount) {
    return 'Max $amount';
  }

  @override
  String get swap_amount_below_limit => 'Your amount is below this limit';

  @override
  String get swap_amount_above_limit => 'Your amount is above this limit';

  @override
  String get swap_quick_subtitle => 'We picked the best available offer for your pair.';

  @override
  String get swap_rate_type => 'Rate type';

  @override
  String get swap_estimated_time_label => 'Estimated time';

  @override
  String swap_minutes(String duration) {
    return '$duration min';
  }

  @override
  String get swap_fees => 'Fees';

  @override
  String get swap_fees_included => 'All fees included';

  @override
  String get swap_rate_refresh => 'Rate refresh';

  @override
  String get swap_continue => 'Continue';

  @override
  String get swap_see_all_offers => 'See all offers';

  @override
  String swap_next_add_address(String currency) {
    return 'Next, add your $currency wallet address.';
  }

  @override
  String get swap_select_coin_send => 'Select coin to send';

  @override
  String get swap_select_coin_get => 'Select coin to get';

  @override
  String get swap_search_coin => 'Search token name or address';

  @override
  String get swap_network => 'Network';

  @override
  String get swap_more => 'More';

  @override
  String get swap_category => 'Category';

  @override
  String get swap_rwa => 'RWA';

  @override
  String get swap_private => 'Private';

  @override
  String get swap_hot => 'Hot';

  @override
  String get swap_most_popular => 'Most popular';

  @override
  String get swap_all_coins => 'All coins';

  @override
  String get swap_search_results => 'Search results';

  @override
  String swap_found_count(int count) {
    return '$count found';
  }

  @override
  String swap_coins_on(String network) {
    return 'Coins on $network';
  }

  @override
  String get swap_select_network => 'Select network';

  @override
  String get swap_search_network => 'Search a network';

  @override
  String get swap_back_to_coins => 'Back to coins';

  @override
  String get swap_no_coins_found => 'No coins found';

  @override
  String get swap_no_coins_hint => 'Check the spelling, switch the network to All, or paste the token address.';

  @override
  String get swap_clear_search => 'Clear search';

  @override
  String get swap_no_networks_found => 'No networks found';

  @override
  String get swap_no_networks_hint => 'Check the spelling, or try the network\'s short code, such as BDX.';
}
