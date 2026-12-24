import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/screens/base_page.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../routes.dart';
import '../../util/clipboard_helper.dart';
import '../../util/network_provider.dart';
import '../util/data_class.dart';
import '../util/utils.dart';
import 'number_stepper.dart';

class SwapTransactionUnPaidPage extends BasePage {
  SwapTransactionUnPaidPage({required this.transactionStatus});

  final GetTransactionStatus transactionStatus;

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
    return SwapTransactionUnPaidHome(transactionStatus: transactionStatus);
  }
}

class SwapTransactionUnPaidHome extends StatefulWidget {
  SwapTransactionUnPaidHome({required this.transactionStatus});

  final GetTransactionStatus transactionStatus;

  @override
  State<SwapTransactionUnPaidHome> createState() => _SwapTransactionUnPaidHomeState();
}

class _SwapTransactionUnPaidHomeState extends State<SwapTransactionUnPaidHome> {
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

  late GetTransactionStatus transactionStatus;
  late NetworkProvider networkProvider;

  @override
  void initState() {
    transactionStatus = widget.transactionStatus;
    super.initState();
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
        return body(
            screenWidth,
            screenHeight,
            settingsStore,
            scrollController,networkProvider);
      }
    );
  }

  Widget body(
      double screenWidth,
      double screenHeight,
      SettingsStore settingsStore,
      ScrollController scrollController, NetworkProvider networkProvider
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
                            child: exchangeNotPaidScreen(settingsStore,networkProvider),
                          ),
                        ),
                      ),
                    ));
              }),
        ),
      ],
    );
  }

  Widget exchangeNotPaidScreen(SettingsStore settingsStore, NetworkProvider networkProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pairsWidget(settingsStore: settingsStore, from: transactionStatus.transactionModel.currencyFrom, to: transactionStatus.transactionModel.currencyTo),
        //Not Paid Details
        Container(
          width: MediaQuery.sizeOf(context).width,
          margin: EdgeInsetsDirectional.only(start: 5, end: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              //Not Paid Title
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  isFailed(transactionStatus.status) ?
                  SvgPicture.asset(
                    'assets/images/swap/swap_failed.svg',
                    colorFilter: ColorFilter.mode(Colors.red, BlendMode.srcIn),
                    width: 20,
                    height: 20,
                  ) : SvgPicture.asset(
                    'assets/images/swap/swap_overdue.svg',
                    colorFilter: ColorFilter.mode(settingsStore.isDarkTheme
                        ? Color(0xffAFAFBE)
                        : Color(0xff737373), BlendMode.srcIn),
                    width: 20,
                    height: 20,
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    validateStatus(transactionStatus.status),
                    style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: isFailed(transactionStatus.status) ? Colors.red :settingsStore.isDarkTheme
                            ? Color(0xffAFAFBE)
                            : Color(0xff737373)),
                  ),
                ],
              ),
              //Transaction ID Details
              Container(
                  width: MediaQuery.sizeOf(context).width,
                  margin: EdgeInsetsDirectional.only(top: 10.0, bottom: 10.0),
                  padding: EdgeInsetsDirectional.all(10),
                  decoration: BoxDecoration(
                    color: settingsStore.isDarkTheme
                        ? Colors.transparent
                        : Color(0xffFFFFFF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: settingsStore.isDarkTheme
                          ? Color(0xff484856)
                          : Color(0xffDADADA),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        flex: 1,
                        child: Text(
                          tr(context).transaction_details_transaction_id,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xffAFAFBE)
                                  : Color(0xff737373)),
                        ),
                      ),
                      Flexible(
                        flex: 1,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                transactionStatus.transactionModel.txnId,
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: settingsStore.isDarkTheme
                                        ? Color(0xffEBEBEB)
                                        : Color(0xff222222)),
                              ),
                            ),
                            SizedBox(
                              width: 5,
                            ),
                            InkWell(
                              onTap: () async {
                                await ClipboardHelper.copyWithAutoClear(transactionStatus.transactionModel.txnId);
                                await Fluttertoast.showToast(
                                  msg: tr(context).copied,
                                  toastLength: Toast.LENGTH_SHORT, // Toast duration (short or long)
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
                        ),
                      )
                    ],
                  )),

              Table(
                children: [
                  //Amount from and Amount To Details
                  TableRow(children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: 10.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(context).swap_amount_from,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffAFAFBE)
                                    : Color(0xff737373)),
                          ),
                          SizedBox(
                            height: 5,
                          ),
                          Text(
                            '${toStringAsFixed(transactionStatus.transactionModel.amountFrom)} ${transactionStatus.transactionModel.currencyFrom.toUpperCase()}',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffFFFFFF)
                                    : Color(0xff222222)),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: 10.0, start: 10.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(context).swap_amount_to,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffAFAFBE)
                                    : Color(0xff737373)),
                          ),
                          SizedBox(
                            height: 5,
                          ),
                          Text(
                            '${toStringAsFixed(transactionStatus.transactionModel.amountTo)} ${transactionStatus.transactionModel.currencyTo.toUpperCase()}',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffFFFFFF)
                                    : Color(0xff222222)),
                          ),
                        ],
                      ),
                    )
                  ]),
                ],
              ),
              //Recipient Address Details
              Container(
                width: MediaQuery.sizeOf(context).width,
                margin: EdgeInsetsDirectional.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context).transaction_details_recipient_address,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: settingsStore.isDarkTheme
                              ? Color(0xffAFAFBE)
                              : Color(0xff737373)),
                    ),
                    SizedBox(
                      height: 5,
                    ),
                    Text(
                      transactionStatus.transactionModel.payoutAddress ?? '---',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: settingsStore.isDarkTheme
                              ? Color(0xffFFFFFF)
                              : Color(0xff222222)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        //Not Paid Warning Info
        Container(
            margin: EdgeInsetsDirectional.only(top: 20, bottom: 20),
            padding: EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: Color(0xff00AD07).withAlpha(25),
              border: Border.all(
                color: Color(0xff00AD07).withAlpha(25),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 3.0),
                  child: Icon(Icons.info_outline,
                      size: 15,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffD1D1DB)
                          : Color(0xff77778B)),
                ),
                SizedBox(
                  width: 5,
                ),
                Expanded(
                  child: Text(
                    tr(context).swap_funds_not_received,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: settingsStore.isDarkTheme
                            ? Color(0xffAFAFBE)
                            : Color(0xff77778B)),
                  ),
                ),
              ],
            )),
        //Confirm and Make Payment Button
        Align(
          alignment: Alignment.center,
          child: ElevatedButton(
            onPressed: () {
              if(networkProvider.isConnected) {
                Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
                    Routes.swapExchange, (route) => route.isFirst,
                    arguments: transactionStatus.walletAddress);
              } else {
                Fluttertoast.showToast(
                  msg: tr(context).networkErrorCheckConnection,
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.BOTTOM,
                  textColor: Colors.white,
                  backgroundColor: Color(0xff8B1C1C),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xff0BA70F),
              padding:
              EdgeInsetsDirectional.only(top: 10, bottom: 10, start: 50, end: 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  'assets/images/swap/swap_restart.svg',
                  colorFilter: ColorFilter.mode(Colors.white, BlendMode.srcIn),
                  width: 12,
                  height: 12,
                ),
                SizedBox(
                  width: 10,
                ),
                Text(tr(context).swap_start_over,
                    style: TextStyle(
                        color: Color(0xffffffff),
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        )
      ],
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  String validateStatus(String? status) {
    if(status == "failed") {
      return tr(context).swap_failed;
    } else if(status == "refunded") {
      return tr(context).swap_status_refunded;
    } else if(status == "expired") {
      return tr(context).swap_expired;
    } else {
      return tr(context).swap_overdue;
    }
  }

  bool isFailed(String? status) {
    return status == "failed";
  }
}
