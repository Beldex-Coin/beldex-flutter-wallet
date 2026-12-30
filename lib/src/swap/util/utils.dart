import 'dart:convert';
import 'dart:io';

import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/node/sync_status.dart';
import 'package:beldex_wallet/src/swap/database/swap_transaction_history_model.dart';
import 'package:beldex_wallet/src/swap/exchange/models/order_info.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'package:beldex_wallet/src/swap/model/create_transaction_model.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'data_class.dart';
import 'package:path/path.dart' as p;

import 'circular_progress_bar.dart';
import 'swap_coin_svg_image.dart';

const swapTransactionsListKey = "swap_transaction_list";

Widget swapCoinImage(String? url, {double? width, double? height, Color? color}) {
  if (url == null || url.isEmpty) return Icon(Icons.error, size: width ?? 15);
  final List<double> grayscaleMatrix = [
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0,      0,      0,      1, 0,
  ];
  Widget image;
  if (url.toLowerCase().endsWith('.svg')) {
    image = SwapCoinSvgImage(
      url: url,
      width: width,
      height: height,
      color: color,
    );
  } else {
    image = CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      placeholder: (context, url) => SizedBox(
        width: width,
        height: height,
        child: circularProgressBar(color ?? Color(0xff737373), 1.0),
      ),
      errorWidget: (context, url, error) => Icon(Icons.error, size: width ?? 15),
    );
  }
  return ColorFiltered(
    colorFilter: ColorFilter.matrix(grayscaleMatrix),
    child: image,
  );
}

String toStringAsFixed(String? amount) {
  if (amount == null || amount.trim().isEmpty) {
    return "0.0";
  }

  try {
    final double d = double.parse(amount);
    return d >= 1.00 ? d.toStringAsFixed(4) : d.toStringAsFixed(8);
  } catch (e) {
    return "0.0";
  }
}

String getDate(int timeStamp, {String? locale}) {
  final date = DateTime.fromMillisecondsSinceEpoch(timeStamp);
  return DateFormat('dd MMM yyyy', locale).format(date);
}

String getDateAndTime(int timeStamp, {String? locale}) {
  final date = DateTime.fromMillisecondsSinceEpoch(timeStamp);
  return DateFormat('dd MMM yyyy, HH:mm:ss', locale).format(date);
}

String getTransactionDate(int timeStamp, {String? locale}) {
  final date = DateTime.fromMillisecondsSinceEpoch(timeStamp);
  return DateFormat('dd MMM yyyy', locale).format(date);
}

String getTransactionTime(int timeStamp, {String? locale}) {
  final date = DateTime.fromMillisecondsSinceEpoch(timeStamp);
  return DateFormat('HH:mm:ss', locale).format(date);
}

String truncateMiddle(String input, {int start = 3, int end = 3}) {
  if (input.length <= start + end) return input;
  return '${input.substring(0, start)}...${input.substring(input.length - end)}';
}

String processUrl(String? url, String? hash) {
  if (url == null || !url.contains('/') || hash == null) return "";

  final int index = url.lastIndexOf('/');
  final String trimmed = url.substring(0, index + 1);

  return '$trimmed$hash';
}

/// The explorer page for the deposit, taken from a SwapSpace order, which
/// lists it in `blockExplorerTransactionUrl.from`. Its coin list has no
/// explorer address. Returns '' when the order has no link or no hash yet.
String swapspaceInputHashUrl(dynamic order, String? hash) {
  final links = order is Map ? order['blockExplorerTransactionUrl'] : null;
  final url = links is Map ? '${links['from'] ?? ''}'.trim() : '';
  if (url.isEmpty || hash == null || hash.isEmpty) return '';
  if (url.contains(hash)) return url;
  final placeholder = RegExp(r'\{[^}]*\}|\$\$');
  if (placeholder.hasMatch(url)) return url.replaceAll(placeholder, hash);
  return url.endsWith('/') || url.endsWith('=') ? '$url$hash' : '$url/$hash';
}

Future<void> openUrl({required MethodChannel methodChannelPlatform, required String? url}) async => await methodChannelPlatform.invokeMethod("action_view",<String, dynamic>{
  'url': url,
});

/// Terms of Use URL for the given exchange. Falls back to Changelly's when
/// the exchange is not Quickex.
String termsOfUseUrl(bool isQuickex, {bool isSwapspace = false}) =>
    isSwapspace
        ? 'https://swapspace.co/terms'
        : isQuickex
        ? 'https://quickex.io/docs/terms-of-use'
        : 'https://changelly.com/terms-of-use';

/// Privacy Policy URL for the given exchange. Falls back to Changelly's when
/// the exchange is not Quickex.
String privacyPolicyUrl(bool isQuickex, {bool isSwapspace = false}) =>
    isSwapspace
        ? 'https://swapspace.co/privacy-policy'
        : isQuickex
        ? 'https://quickex.io/docs/privacy-policy'
        : 'https://changelly.com/privacy-policy';

Future<void> storeTransactionIds(String fileName, String key, dynamic transactionId) async {
  try {
    // Get the documents directory
    final dir = await getApplicationDocumentsDirectory();
    final filePath = p.join(dir.path, fileName);
    final file = File(filePath);

    // Ensure the directory exists
    if (!(await dir.exists())) {
      await dir.create(recursive: true);
    }

    Map<String, dynamic> data = {};

    // Check if the file exists
    if (await file.exists()) {
      final jsonString = await file.readAsString();
      if (jsonString.trim().isNotEmpty) {
        try {
          data = jsonDecode(jsonString);
        } catch (e) {
          print('Failed to parse JSON, initializing empty structure.');
        }
      }
    } else {
      await file.create();
    }

    // Add value to the array at the specified key
    if (data.containsKey(key) && data[key] is List) {
      data[key].add(transactionId);
    } else {
      data[key] = [transactionId];
    }
    // Encode the updated data back to JSON
    final updatedJsonString = jsonEncode(data);
    // Write back to file
    await file.writeAsString(updatedJsonString);
    print('Transaction id added successfully');
  } catch (e) {
    print('Error adding value to JSON: $e');
  }
}

Future<List<String>> getTransactionIds(String fileName, String key) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final filePath = p.join(dir.path, fileName);
    final file = File(filePath);

    // Ensure the directory exists
    if (!(await dir.exists())) {
      await dir.create(recursive: true);
    }

    if (!(await file.exists())) {
      print("File does not exist.");
      return [];
    }

    final jsonString = await file.readAsString();
    final Map<String, dynamic> data = jsonDecode(jsonString);

    if (data.containsKey(key) && data[key] is List) {
      final List<String> array = (data[key] as List).cast<String>();
      return array;
    } else {
      print("Key not found or is not a list.");
      return [];
    }
  } catch (e) {
    print("Error reading JSON: $e");
    return [];
  }
}

bool syncStatus(SyncStatus status) {
  return status is SyncedSyncStatus || status.blocksLeft == 0;
}

/// When the exchange stops waiting for the deposit, if it said so.
DateTime? swapExpiry(SwapTransactionHistoryModel transaction) {
  final timestamps = transaction.rawResponseMap?['timestamps'];
  if (timestamps is! Map) return null;
  return parseSwapspaceTime(timestamps['expiresAt']);
}

/// Formats the pay-in confirmation count of a swap with proper pluralization.
/// Accepts an int, num, or a numeric String (as returned by the exchange APIs);
/// non-numeric/null values default to 0.
String formatBlockConfirmations(AppLocalizations t, dynamic confirmations) {
  final count = confirmations is num
      ? confirmations.toInt()
      : (int.tryParse('${confirmations ?? ''}') ?? 0);
  return count == 1 ? t.blockConfirmed(count) : t.blocksConfirmed(count);
}

Coins btcCoin = Coins('BTC', 'Bitcoin', "", 'bitcoin', 'BTC');
Coins bdxCoin = Coins('BDX', 'Beldex', "", 'beldex', 'BDX');

Widget pairsWidget({required SettingsStore settingsStore, required String? from, required String? to}) {
  return Center(
    child: Container(
      margin: EdgeInsetsDirectional.only(bottom: 10, top: 5),
      padding: EdgeInsetsDirectional.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: settingsStore.isDarkTheme ? Color(0xff333343) : Color(0xffffffff),
        borderRadius:BorderRadius.all(Radius.circular(6)),
        border: Border.all(
            color: Color(0xff00AD07)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            from?.toUpperCase() ?? "",
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: settingsStore.isDarkTheme
                    ? Color(0xffFFFFFF)
                    : Color(0xff060606)),
          ),
          SizedBox(width: 5,),
          SvgPicture.asset(
            'assets/images/swap/swap_icon.svg',
            width: 12,
            height: 12,
          ),
          SizedBox(width: 5,),
          Text(
            to?.toUpperCase() ?? "",
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: settingsStore.isDarkTheme
                    ? Color(0xffFFFFFF)
                    : Color(0xff060606)),
          ),
        ],
      ),
    ),
  );
}

String networkWithUppercase(String? blockChain) {
  return (blockChain?.isNotEmpty ?? false)
      ? blockChain!.replaceAll("_", " ").toUpperCase()
      : "...";
}

Widget networkWidget(BuildContext context, SettingsStore settingsStore, String? network) {
  return Flexible(
    flex: 1,
    child: Container(
      margin: EdgeInsetsDirectional.only(start: 3, top: 3, bottom: 3),
      padding: EdgeInsetsDirectional.all(10),
      decoration: BoxDecoration(
          border: Border.all(
            color: settingsStore.isDarkTheme
                ? Color(0xff4F4F70)
                : Color(0xffDADADA),
          ),
          borderRadius: BorderRadius.all(Radius.circular(8))),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
            text: tr(context).swap_network_label,
            style: TextStyle(
                color: settingsStore.isDarkTheme
                    ? Color(0xffAFAFBE)
                    : Color(0xff737373),
                fontSize: 14,
                fontWeight: FontWeight.w500),
            children: [
              TextSpan(
                  text: networkWithUppercase(network),
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffFFFFFF)
                          : Color(0xff222222)))
            ]),
      ),
    ),
  );
}

Widget networkTextWidget(BuildContext context, String? toBlockChain) {
  return Text('${tr(context).swap_network_label}$toBlockChain',
      style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xff00AD07)));
}

String networkWithLowercase(String? blockChain) {
  return (blockChain?.isNotEmpty ?? false)
      ? blockChain!.replaceAll("_", " ").toLowerCase()
      : "...";
}

int toMsEpoch(dynamic value) {
  final now = DateTime.now().millisecondsSinceEpoch;

  if (value == null || value.toString().isEmpty) {
    return now;
  }

  // Handle date strings such as:
  // "2025-01-21T12:00:00Z"
  if (value is String && num.tryParse(value) == null) {
    final date = DateTime.tryParse(value);

    return date?.millisecondsSinceEpoch ?? now;
  }

  final num? number = value is num
      ? value
      : num.tryParse(value.toString());

  if (number == null) {
    return now;
  }

  final int digits = number.abs().floor().toString().length;

  // Nanoseconds → milliseconds
  if (digits >= 19) {
    return (number / 1000000).floor();
  }

  // Microseconds → milliseconds
  if (digits >= 16) {
    return (number / 1000).floor();
  }

  // Milliseconds
  if (digits >= 11) {
    return number.floor();
  }

  // Seconds → milliseconds
  return (number * 1000).floor();
}

/// Returns true if the given timestamp is within the last 3 hours.
/// Parses various timestamp forms via [toMsEpoch]; a missing/invalid value
/// falls back to now, which counts as "within 3 hours".
bool isWithin3Hours(dynamic value) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final ts = toMsEpoch(value);
  return now - ts <= const Duration(hours: 3).inMilliseconds;
}

/// Convert a common [OrderInfo] (from any exchange) into the historical
/// Changelly-shaped [CreateTransactionModel] used by the downstream screens.
///
/// For Changelly the raw response already IS a [Result], so it is passed
/// through untouched (preserving every field incl. payTill/rawResponse).
/// For other exchanges a [Result] is built from the common [OrderInfo] fields.
CreateTransactionModel orderInfoToCreateTransactionModel(OrderInfo? order) {
  if (order == null) {
    return CreateTransactionModel(error: Error(message: 'Order creation failed'));
  }

  final result = Result(
    id: order.orderId,
    type: order.type,
    networkFee: order.networkFee,
    apiExtraFee: order.apiExtraFee,
    payinAddress: order.payinAddress,
    payinExtraId: order.payinExtraId,
    payoutAddress: order.payoutAddress,
    payoutExtraId: order.payoutExtraId,
    refundAddress: order.refundAddress,
    refundExtraId: order.refundExtraId,
    amountExpectedFrom: order.amountExpectedFrom,
    amountTo: order.amountTo,
    amountExpectedTo: order.amountExpectedTo,
    status: order.status,
    currencyFrom: order.currencyFrom,
    currencyTo: order.currencyTo,
    createdAt: order.createdAt,
    payinConfirmations: order.payinConfirmations,
    trackUrl: order.rawResponse is Map<String, dynamic> ? order.rawResponse['trackUrl']?.toString() : null,
  );
  return CreateTransactionModel(result: result, payTill: order.payTill, orderInfo: order);
}

String formatBeldexDisplayAmount(String value) {
  final normalized = value.replaceAll(',', '.').trim();
  final parsed = double.tryParse(normalized);
  if (parsed == null) {
    return normalized;
  }

  final formatter = NumberFormat.decimalPattern('en_us')
    ..minimumFractionDigits = 0
    ..maximumFractionDigits = 9;
  return formatter.format(parsed);
}

String localizedNotEnoughFundsError(String error, AppLocalizations l10n) {
  final balanceMatch = RegExp(r'overall balance only\s+([0-9.,]+)', caseSensitive: false)
      .firstMatch(error);
  final amountMatch = RegExp(r'sent amount\s+([0-9.,]+)', caseSensitive: false)
      .firstMatch(error);

  final balance = formatBeldexDisplayAmount(balanceMatch?.group(1) ?? '0');
  final amount = formatBeldexDisplayAmount(amountMatch?.group(1) ?? '0');

  return l10n.not_enough_money_to_transfer(amount, balance);
}
