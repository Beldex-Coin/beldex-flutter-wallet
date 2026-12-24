import 'dart:async';
import 'dart:math';

import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/screens/base_page.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:beldex_wallet/src/swap/database/swap_transaction_history_model.dart';
import 'package:beldex_wallet/src/swap/model/get_transactions_model.dart';
import 'package:beldex_wallet/src/swap/provider/get_transactions_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:beldex_wallet/src/util/generate_name.dart';

import '../../../palette.dart';
import '../../../routes.dart';
import '../../util/clipboard_helper.dart';
import '../../util/network_provider.dart';
import '../../widgets/no_internet.dart';
import '../exchange/exchange_manager.dart';
import '../provider/get_currencies_full_provider.dart';
import '../util/circular_progress_bar.dart';
import '../util/data_class.dart';
import '../util/utils.dart';
import '../database/swap_txn_history.dart';
import 'number_stepper.dart';

class SwapExchangingPage extends BasePage {
  SwapExchangingPage({required this.transactionDetails});

  final TransactionDataWithWalletAddress transactionDetails;

  @override
  bool get isModalBackButton => false;

  @override
  String getTitle(AppLocalizations t) => t.swap;

  @override
  Color get textColor => Colors.white;

  @override
  Widget trailing(BuildContext context) {
    return Container();
  }

  @override
  Widget? leading(BuildContext context) {
    return leadingIcon(context);
  }

  @override
  Widget body(BuildContext context) {
    return SwapExchangingHome(transactionDetails: transactionDetails);
  }
}

class SwapExchangingHome extends StatefulWidget {
  SwapExchangingHome({required this.transactionDetails});

  final TransactionDataWithWalletAddress transactionDetails;

  @override
  State<SwapExchangingHome> createState() => _SwapExchangingHomeState();
}

class _SwapExchangingHomeState extends State<SwapExchangingHome> {
  int currentStep = 4;
  int stepLength = 4;
  bool complete = false;

  void next() {
    if (currentStep <= stepLength) {
      goTo(currentStep + 1);
    }
  }

  void back() {
    if (currentStep > 1) {
      goTo(currentStep - 1);
    }
  }

  void goTo(int step) {
    setState(() => currentStep = step);
    if (currentStep > stepLength) {
      setState(() => complete = true);
    }
  }

  late SwapTransactionHistoryModel transactionDetails;
  String _walletAddress = "";
  late Timer timer;
  late StreamController<GetTransactionsModel> _getStatusStreamController;
  static const methodChannelPlatform = MethodChannel("io.beldex.wallet/beldex_wallet_channel");
  late GetCurrenciesFullProvider getCurrenciesFullProvider;
  late GetTransactionsProvider getTransactionsProvider;
  bool _isInitializedCurrencyFullProvider = false;
  bool _isInitializedTransactionsProvider = false;
  bool _errorShownCurrencyFull = false;
  bool _errorShownTransactions = false;
  late NetworkProvider networkProvider;

  @override
  void initState() {
    transactionDetails = widget.transactionDetails.transactionModel;
    _walletAddress = widget.transactionDetails.walletAddress;
    // Create a stream controller and get status to the stream.
    _getStatusStreamController = StreamController<GetTransactionsModel>();
    getTransactionsProvider = Provider.of<GetTransactionsProvider>(context, listen: false);
    getTransactionsProvider.addListener(_onStatusUpdate);
    Future.delayed(Duration(seconds: 2), () {
      _pollStatus();
      if (!mounted) return;
      timer = Timer.periodic(Duration(seconds: 30), (timer) {
        if (!mounted && !networkProvider.isConnected) return;
        _pollStatus();
      }); // Start adding getStatus api result to the stream.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Provider.of<GetCurrenciesFullProvider>(context, listen: false).getCurrenciesFullData(context);
      });
    });
    super.initState();
  }

  String get _exchangeName =>
      widget.transactionDetails.exchangeName ??
      ExchangeManager.selectedType?.name ??
      'changelly';

  void _pollStatus() {
    getTransactionsProvider.getTransactionsData(context, {"id": transactionDetails.txnId, "destinationAddress": "${transactionDetails.payoutAddress}"}, exchangeName: _exchangeName);
  }

  void _onStatusUpdate() {
    final value = getTransactionsProvider.data;
    if (value == null || value.result == null || value.result!.isEmpty) return;
    if (!_getStatusStreamController.isClosed) {
      _getStatusStreamController.sink.add(value);
    }
    final status = value.result!.first.status ?? '';
    switch (status) {
      case "finished" :
        {
          //Completed Screen
          Future.delayed(Duration(seconds: 3), () {
            Navigator.of(context).pushNamedAndRemoveUntil(
                Routes.swapCompleted, (route) => route.isFirst,
                arguments: TransactionStatus(
                    transactionDetails, status, _walletAddress, exchangeName: widget.transactionDetails.exchangeName ?? ExchangeManager.selectedType?.name ?? 'changelly'));
          });
          break;
        }
      case "refunded" :
      case "failed" :
      case "overdue" :
      case "expired" :
        {
          //Failed, Overdue and Expired Screen
          Future.delayed(Duration(seconds: 3), () {
            Navigator.of(context).pushNamedAndRemoveUntil(
                Routes.swapUnPaid, (route) => route.isFirst,
                arguments: TransactionStatus(
                    transactionDetails, status, _walletAddress, exchangeName: widget.transactionDetails.exchangeName ?? ExchangeManager.selectedType?.name ?? 'changelly'));
          });
          break;
        }
      default: {
        break;
      }
    }
  }

  String? _txStatus(GetTransactionsModel? model) {
    if (model == null || model.result == null || model.result!.isEmpty) {
      return null;
    }
    return model.result!.first.status;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final settingsStore = Provider.of<SettingsStore>(context);
    final scrollController = ScrollController(keepScrollOffset: true);
    return Consumer<NetworkProvider>(
        builder: (context, networkProvider, child) {
          this.networkProvider = networkProvider;
        return StreamBuilder<GetTransactionsModel>(
          stream: _getStatusStreamController.stream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: circularProgressBar(Color(0xff0BA70F), 4.0)); // Display a loading indicator when waiting for data.
            } else if (snapshot.hasError || !snapshot.hasData || !networkProvider.isConnected) {
              return noInternet(settingsStore, screenWidth, tr(context)); // Display an error message if an error occurs. or Display a message when no data is available.
            } else {
              return body(
                  screenWidth,
                  screenHeight,
                  settingsStore,
                  scrollController,
                  snapshot.data,
                  transactionDetails, networkProvider);
            }
          },
        );
      }
    );
  }

  Widget body(
    double screenWidth,
    double screenHeight,
    SettingsStore settingsStore,
    ScrollController scrollController,
    GetTransactionsModel? responseData,
    SwapTransactionHistoryModel transactionDetails, NetworkProvider networkProvider,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 15),
          child: NumberStepper(
            totalSteps: stepLength,
            width: MediaQuery.sizeOf(context).width,
            curStep: currentStep,
            stepCompleteColor: Colors.blue,
            currentStepColor: Color(0xff20D030),
            inactiveColor: Color(0xffbababa),
            lineWidth: 2,
          ),
        ),
        Expanded(
          child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
                child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Card(
                  margin:
                      EdgeInsetsDirectional.only(top: 15, start: 10, end: 10, bottom: 15),
                  elevation: 0,
                  color: settingsStore.isDarkTheme
                      ? Color(0xff24242f)
                      : Color(0xfff3f3f3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(15.0),
                    width: screenWidth,
                    height: double.infinity,
                    child: exchangingScreen(
                        settingsStore, responseData, transactionDetails, networkProvider),
                  ),
                ),
              ),
            ));
          }),
        ),
      ],
    );
  }


  Widget exchangingScreen(SettingsStore settingsStore,
      GetTransactionsModel? responseData, SwapTransactionHistoryModel transactionDetails, NetworkProvider networkProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pairsWidget(settingsStore: settingsStore, from: transactionDetails.currencyFrom, to: transactionDetails.currencyTo),
        //Exchanging Title
        Text(
          tr(context).swap_exchanging,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: settingsStore.isDarkTheme
                  ? Color(0xffFFFFFF)
                  : Color(0xff060606)),
        ),
        //Progress bar
        Container(
          height: 3,
          margin: EdgeInsetsDirectional.only(top: 20, bottom: 10),
          child: LinearProgressIndicator(
            backgroundColor: settingsStore.isDarkTheme
                ? Color(0xff32324A)
                : Color(0xffFFFFFF),
            valueColor: AlwaysStoppedAnimation<Color>(BeldexPalette.belgreen),
            value: responseData!.result!.isNotEmpty &&
                _txStatus(responseData) == "confirming" ? 0.3 : _txStatus(responseData) == "exchanging"
            ? 0.6 : _txStatus(responseData) == "sending" ? 0.9 : _txStatus(responseData) == "finished" ? 1.0 : 0.0,
          ),
        ),
        Container(
            width: MediaQuery.sizeOf(context).width,
            child: Column(
              children: [
                //Confirming in progress Details
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 5.0),
                    child: (_txStatus(responseData)?.isNotEmpty ?? false) &&
                        _txStatus(responseData) == "confirming"
                        ? SizedBox(
                        width: 15,
                        height: 15,
                        child: circularProgressBar(Color(0xff0BA70F), 2.0))
                        : SvgPicture.asset(
                      'assets/images/swap/swap_confirmed.svg',
                      colorFilter: ColorFilter.mode((_txStatus(responseData)?.isNotEmpty ?? false) &&
                          (_txStatus(responseData) == "exchanging" || _txStatus(responseData) == "sending" || _txStatus(responseData) == "finished") ? Color(0xff0BA70F) : settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373), BlendMode.srcIn),
                      width: 15,
                      height: 15,
                    ),
                  ),
                  SizedBox(width: 10),
                  Flexible(
                    flex: 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment : MainAxisAlignment.start,
                          children: [
                            Text(
                              (_txStatus(responseData) == "exchanging" || _txStatus(responseData) == "sending" || _txStatus(responseData) == "finished") ? tr(context).swap_confirmed :tr(context).swap_confirming_in_progress,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: settingsStore.isDarkTheme
                                      ? Color(0xffEBEBEB)
                                      : Color(0xff222222)),
                            ),
                            SizedBox(width: 5,),
                            (_txStatus(responseData) == "exchanging" || _txStatus(responseData) == "sending" || _txStatus(responseData) == "finished") ? SvgPicture.asset(
                              'assets/images/swap/swap_done.svg',
                              colorFilter: ColorFilter.mode((_txStatus(responseData)?.isNotEmpty ?? false) &&
                                  (_txStatus(responseData) == "exchanging" || _txStatus(responseData) == "sending" || _txStatus(responseData) == "finished") ? Color(0xff0BA70F) : settingsStore.isDarkTheme
                                  ? Color(0xffAFAFBE)
                                  : Color(0xff737373), BlendMode.srcIn),
                              width: 12,
                              height: 12,
                            ) : Container(),
                          ],
                        ),
                        SizedBox(height: 5),
                        Text(
                          tr(context).swap_confirmed_in_blockchain(
                              transactionDetails.currencyFrom.toUpperCase(),
                              transactionDetails.currencyTo.toUpperCase()),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xffAFAFBE)
                                  : Color(0xff737373)),
                        ),
                        SizedBox(height: 5),
                        Consumer<GetCurrenciesFullProvider>(
                            builder: (context, getCurrenciesFullProvider, child) {
                              this.getCurrenciesFullProvider = getCurrenciesFullProvider;
                              _isInitializedCurrencyFullProvider = true;
                              if(getCurrenciesFullProvider.error != null && !_errorShownCurrencyFull) {
                                _errorShownCurrencyFull = true;
                                Fluttertoast.showToast(
                                  msg: tr(context).networkErrorCheckConnection,
                                  toastLength: Toast.LENGTH_SHORT,
                                  gravity: ToastGravity.BOTTOM,
                                  textColor: Colors.white,
                                  backgroundColor: Color(0xff8B1C1C),
                                );
                              }
                              if (getCurrenciesFullProvider.loading) {
                                return Center(child: circularProgressBar(Color(0xff0BA70F), 1.0));
                              } else {
                                if (getCurrenciesFullProvider.data.isNotEmpty &&
                                    getCurrenciesFullProvider.loading == false) {
                                  final currencyDetails = getCurrenciesFullProvider.data;
                                  return InkWell(
                                    onTap: (){
                                      if (transactionDetails.exchange == 'swapspace') {
                                        final url = swapspaceInputHashUrl(
                                            responseData.orderInfo?.rawResponse,
                                            responseData.result?[0].payinHash);
                                        if (url.isNotEmpty) {
                                          openUrl(methodChannelPlatform: methodChannelPlatform, url: url);
                                        }
                                        return;
                                      }
                                      for (var item in currencyDetails) {
                                        if(item.ticker == transactionDetails.currencyFrom) {
                                          final url = processUrl(item.transactionUrl, responseData.result?[0].payinHash);
                                          if(url.trim().isNotEmpty){
                                            openUrl(methodChannelPlatform: methodChannelPlatform, url: url);
                                          }
                                        }
                                      }
                                    },
                                    child: Text(
                                      tr(context).swap_see_input_hash_in_explorer,
                                      style: TextStyle(
                                          decoration: TextDecoration.underline,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: settingsStore.isDarkTheme
                                              ? Color(0xffEBEBEB)
                                              : Color(0xff222222)),
                                    ),
                                  );
                                } else {
                                  return Container();
                                }
                              }
                            })
                      ],
                    ),
                  )
                ]),
                Container(
                  margin: EdgeInsetsDirectional.only(top: 10.0, bottom: 10.0),
                  height: 1,
                  color: settingsStore.isDarkTheme
                      ? Color(0xff8787A8)
                      : Color(0xffDADADA),
                ),
                //Exchanging CurrencyFrom to CurrencyTo
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 5.0),
                    child: (_txStatus(responseData)?.isNotEmpty ?? false) &&
                        _txStatus(responseData) == "exchanging"
                        ? SizedBox(
                        width: 15,
                        height: 15,
                        child: circularProgressBar(Color(0xff0BA70F), 2.0))
                        : Transform.rotate(
                          angle: 90 * pi / 180,
                          child: SvgPicture.asset(
                            'assets/images/swap/swap.svg',
                            colorFilter: ColorFilter.mode((_txStatus(responseData)?.isNotEmpty ?? false) &&
                                (_txStatus(responseData) == "sending" || _txStatus(responseData) == "finished") ? Color(0xff0BA70F) : settingsStore.isDarkTheme
                                ? Color(0xffAFAFBE)
                                : Color(0xff737373), BlendMode.srcIn),
                            width: 15,
                            height: 15,
                          ),
                        ),
                  ),
                  SizedBox(width: 10),
                  (_txStatus(responseData) == "sending" || _txStatus(responseData) == "finished") ?
                  Flexible(
                    flex: 1,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            tr(context).swap_done_exchanging(
                                transactionDetails.currencyFrom.toUpperCase(),
                                transactionDetails.currencyTo.toUpperCase()),
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffEBEBEB)
                                    : Color(0xff222222)),
                          ),
                        ),
                        SizedBox(width: 5),
                        (_txStatus(responseData) == "sending" || _txStatus(responseData) == "finished") ? SvgPicture.asset(
                          'assets/images/swap/swap_done.svg',
                          colorFilter: ColorFilter.mode((_txStatus(responseData)?.isNotEmpty ?? false) &&
                              (_txStatus(responseData) == "sending" || _txStatus(responseData) == "finished") ? Color(0xff0BA70F) : settingsStore.isDarkTheme
                              ? Color(0xffAFAFBE)
                              : Color(0xff737373), BlendMode.srcIn),
                          width: 12,
                          height: 12,
                        ) : Container(),
                      ],
                    ),
                  ) :
                  Flexible(
                    flex: 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(context).swap_exchanging_currency(
                              transactionDetails.currencyFrom.toUpperCase(),
                              transactionDetails.currencyTo.toUpperCase()),
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xffEBEBEB)
                                  : Color(0xff222222)),
                        ),
                        SizedBox(height: 5),
                        Text(
                          tr(context).swap_process_wait,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xffAFAFBE)
                                  : Color(0xff737373)),
                        ),
                      ],
                    ),
                  )
                ]),
                Container(
                  margin: EdgeInsetsDirectional.only(top: 10.0, bottom: 10.0),
                  height: 1,
                  color: settingsStore.isDarkTheme
                      ? Color(0xff8787A8)
                      : Color(0xffDADADA),
                ),
                //Sending funds to your wallet
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 5.0),
                    child: (_txStatus(responseData)?.isNotEmpty ?? false) &&
                        _txStatus(responseData) == "sending"
                        ? SizedBox(
                        width: 15,
                        height: 15,
                        child: circularProgressBar(Color(0xff0BA70F), 2.0))
                        : SvgPicture.asset(
                      'assets/images/swap/swap_wallet.svg',
                      colorFilter: ColorFilter.mode((_txStatus(responseData)?.isNotEmpty ?? false) &&
                          _txStatus(responseData) == "finished" ? Color(0xff0BA70F) : settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373), BlendMode.srcIn),
                      width: 15,
                      height: 15,
                    ),
                  ),
                  SizedBox(width: 10),
                  (_txStatus(responseData) == "finished") ?
                  Flexible(
                    flex: 1,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            tr(context).swap_funds_sent_to_wallet,
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffEBEBEB)
                                    : Color(0xff222222)),
                          ),
                        ),
                        SizedBox(width: 5),
                        (_txStatus(responseData) == "finished") ? SvgPicture.asset(
                          'assets/images/swap/swap_done.svg',
                          colorFilter: ColorFilter.mode( (_txStatus(responseData)?.isNotEmpty ?? false) &&
                              (_txStatus(responseData) == "finished") ? Color(0xff0BA70F) : settingsStore.isDarkTheme
                              ? Color(0xffAFAFBE)
                              : Color(0xff737373), BlendMode.srcIn),
                          width: 12,
                          height: 12,
                        ) : Container(),
                      ],
                    ),
                  ) :
                  Flexible(
                    flex: 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(context).swap_sending_funds_to_wallet,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xffEBEBEB)
                                  : Color(0xff222222)),
                        ),
                        SizedBox(height: 5),
                        Text(
                          tr(context).swap_process_wait,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xffAFAFBE)
                                  : Color(0xff737373)),
                        ),
                      ],
                    ),
                  )
                ]),
              ],
            )),
        //History Option Details
        Container(
          width: MediaQuery.sizeOf(context).width,
          margin: EdgeInsetsDirectional.only(top: 25, bottom: 10),
          padding: EdgeInsetsDirectional.all(15),
          decoration: BoxDecoration(
              color: settingsStore.isDarkTheme
                  ? Color(0xff32324A)
                  : Color(0xffFFFFFF),
              borderRadius: BorderRadius.all(Radius.circular(8))),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(context).swap_you_dont_have_to_wait_here,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffFFFFFF)
                          : Color(0xff222222))),
              SizedBox(
                height: 10,
              ),
              RichText(
                text: TextSpan(
                    text: tr(context).swap_you_can_initiate_new_transaction,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: settingsStore.isDarkTheme
                            ? Color(0xffAFAFBE)
                            : Color(0xff737373)),
                    children: [
                      WidgetSpan(child: InkWell(
                        onTap: networkProvider.isConnected ? () {
                          Navigator.of(context).pushNamedAndRemoveUntil(
                              Routes.swapTransactionList, (route) => route.isFirst,
                              arguments: SwapTransactionHistory(widget.transactionDetails.walletAddress, exchangeName: widget.transactionDetails.exchangeName ?? ExchangeManager.selectedType?.name ?? 'changelly'));
                        } : null,
                        child: Text(
                            tr(context).swap_history,
                            style: TextStyle(
                                decoration: TextDecoration.underline,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffFFFFFF)
                                    : Color(0xff222222))),
                      ),)
                    ]),
              ),
            ],
          ),
        ),
        //Transaction Preview
        Container(
          margin: EdgeInsetsDirectional.only(start: 10.0, bottom: 10.0, top: 5.0),
          child: Text(
            tr(context).swap_transaction_preview,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: settingsStore.isDarkTheme
                    ? Color(0xffFFFFFF)
                    : Color(0xff060606)),
          ),
        ),
        Consumer<GetTransactionsProvider>(
            builder: (context, getTransactionsProvider, child) {
              this.getTransactionsProvider = getTransactionsProvider;
              _isInitializedTransactionsProvider = true;
              if(getTransactionsProvider.error != null && !_errorShownTransactions) {
                _errorShownTransactions = true;
                Fluttertoast.showToast(
                  msg: tr(context).networkErrorCheckConnection,
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.BOTTOM,
                  textColor: Colors.white,
                  backgroundColor: Color(0xff8B1C1C),
                );
              }
              if (getTransactionsProvider.loading) {
                return Center(
                    child: circularProgressBar(Color(0xff0BA70F), 2.0));
              } else {
                if (getTransactionsProvider.loading == false &&
                    getTransactionsProvider.data!.result!.isNotEmpty) {
                  final transactionDetails = getTransactionsProvider.data?.result![0];
                  final orderInfo = getTransactionsProvider.data?.orderInfo;
                  if (transactionDetails != null && _walletAddress.isNotEmpty && orderInfo != null) {
                    final details = <String, dynamic>{
                      ...orderInfo.toJson(),
                      'blockchainFrom': null,
                      'blockchainTo': null,
                      'networkFrom': null,
                      'networkTo': null,
                    };
                    SwapTxnHistory.instance.updateTransactionDetails(
                      orderInfo.orderId,
                      _walletAddress,
                      exchangeType: widget.transactionDetails.exchangeName ?? ExchangeManager.selectedType?.name ?? 'changelly',
                      details: details,
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Table(
                        border: TableBorder(
                          top: BorderSide(
                              width: 1,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xff484856)
                                  : Color(0xffDADADA),
                              style: BorderStyle.solid),
                          left: BorderSide(
                              width: 1,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xff484856)
                                  : Color(0xffDADADA),
                              style: BorderStyle.solid),
                          right: BorderSide(
                              width: 1,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xff484856)
                                  : Color(0xffDADADA),
                              style: BorderStyle.solid),
                          verticalInside: BorderSide(
                              width: 1,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xff484856)
                                  : Color(0xffDADADA),
                              style: BorderStyle.solid),
                        ),
                        children: [
                          TableRow(children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                  top: 15, start: 15, end: 15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr(context).transaction_details_transaction_id,
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffAFAFBE)
                                            : Color(0xff737373)),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${transactionDetails?.id}',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: settingsStore.isDarkTheme
                                                ? Color(0xffEBEBEB)
                                                : Color(0xff222222)),
                                      ),
                                      SizedBox(
                                        width: 5,
                                      ),
                                      InkWell(
                                        onTap: () async {
                                          await ClipboardHelper.copyWithAutoClear(transactionDetails!.id.toString());
                                          await Fluttertoast.showToast(
                                            msg: tr(context).copied,
                                            toastLength: Toast
                                                .LENGTH_SHORT, // Toast duration (short or long)
                                            gravity: ToastGravity.BOTTOM,
                                            textColor: settingsStore.isDarkTheme ? Colors.black : Colors.white,// Toast gravity (top, center, or bottom)// Text color
                                            backgroundColor: settingsStore.isDarkTheme ? Colors.grey.shade50 :Colors.grey.shade900,
                                          );
                                        },
                                        child: Icon(
                                          Icons.copy,
                                          color: Color(0xff20D030),
                                          size: 14,
                                        ),
                                      )
                                    ],
                                  )
                                ],
                              ),
                            ),
                          ]),
                          TableRow(children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                  top: 15, start: 15, end: 15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr(context).swap_you_sent,
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffAFAFBE)
                                            : Color(0xff737373)),
                                  ),
                                  Text(
                                    '${toStringAsFixed(transactionDetails?.amountExpectedFrom)} ${transactionDetails?.currencyFrom?.toUpperCase()}',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffEBEBEB)
                                            : Color(0xff222222)),
                                  ),
                                ],
                              ),
                            ),
                          ]),
                          TableRow(children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                  top: 15, start: 15, end: 15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr(context).swap_exchange_rate,
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffAFAFBE)
                                            : Color(0xff737373)),
                                  ),
                                  Text(
                                    '1 ${transactionDetails?.currencyFrom?.toUpperCase()} ~ ${toStringAsFixed(transactionDetails?.rate)} ${transactionDetails?.currencyTo?.toUpperCase()}',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffEBEBEB)
                                            : Color(0xff222222)),
                                  ),
                                ],
                              ),
                            ),
                          ]),
                          TableRow(children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                  top: 15, start: 15, end: 15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr(context).swap_exchange_address(
                                        _exchangeName.capitalized(),
                                        transactionDetails?.currencyFrom?.toUpperCase() ?? ''),
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffAFAFBE)
                                            : Color(0xff737373)),
                                  ),
                                  Text(
                                    '${transactionDetails?.payinAddress}',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffEBEBEB)
                                            : Color(0xff222222)),
                                  ),
                                ],
                              ),
                            ),
                          ]),
                          TableRow(children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                  top: 15, start: 15, end: 15, bottom: 15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr(context).swap_recipient_address_with_currency(
                                        transactionDetails?.currencyTo?.toUpperCase() ?? ''),
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffAFAFBE)
                                            : Color(0xff737373)),
                                  ),
                                  Text(
                                    '${transactionDetails?.payoutAddress}',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffEBEBEB)
                                            : Color(0xff222222)),
                                  ),
                                ],
                              ),
                            ),
                          ]),
                          TableRow(children: [
                            Visibility(
                              visible: transactionDetails?.payinExtraId != null,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                    start: 15, end: 15, bottom: 15),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      transactionDetails?.payinExtraIdName ?? '---',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: settingsStore.isDarkTheme
                                              ? Color(0xffAFAFBE)
                                              : Color(0xff737373)),
                                    ),
                                    Text(
                                      transactionDetails?.payinExtraId ?? '---',
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: settingsStore.isDarkTheme
                                              ? Color(0xffEBEBEB)
                                              : Color(0xff222222)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ]),
                        ],
                      ),
                      Table(
                        border: TableBorder.symmetric(
                          outside: BorderSide(
                              width: 1,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xff484856)
                                  : Color(0xffDADADA),
                              style: BorderStyle.solid),
                          inside: BorderSide(
                              width: 1,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xff484856)
                                  : Color(0xffDADADA),
                              style: BorderStyle.solid),
                        ),
                        children: [
                          TableRow(children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.all(15),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Text(
                                    tr(context).swap_you_get,
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffAFAFBE)
                                            : Color(0xff737373)),
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    '~ ${toStringAsFixed(transactionDetails?.amountExpectedTo)} ${transactionDetails?.currencyTo?.toUpperCase()}',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xffEBEBEB)
                                            : Color(0xff222222)),
                                  ),
                                ],
                              ),
                            ),
                          ]),
                        ],
                      ),
                    ],
                  );
                } else {
                  return Container();
                }
              }
            }),
        SizedBox(
          height: 30,
        )
      ],
    );
  }

  @override
  void dispose() {
    timer.cancel();
    _getStatusStreamController.close();
    if(_isInitializedCurrencyFullProvider) {
      getCurrenciesFullProvider.dispose();
    }
    if(_isInitializedTransactionsProvider) {
      getTransactionsProvider.removeListener(_onStatusUpdate);
    }
    super.dispose();
  }
}
