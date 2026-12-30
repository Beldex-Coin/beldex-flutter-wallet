import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/offers_controller.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/swapspace_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class QuickExchangeChoice {
  const QuickExchangeChoice({this.offer, this.seeAll = false});

  final ExchangeOffer? offer;
  final bool seeAll;
}

/// Shows the best offer of the chosen rate type and asks to continue with it.
Future<QuickExchangeChoice?> showQuickExchangeSheet({
  required BuildContext context,
  required SwapColors colors,
  required SwapspaceOffersController controller,
  required bool fixed,
  String? fromLogo,
  String? toLogo,
}) => showModalBottomSheet<QuickExchangeChoice>(
  context: context,
  // Lets the sheet be as tall as its content.
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: colors.card,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
  ),
  builder: (sheetContext) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _header(sheetContext, colors),
            const SizedBox(height: 12),
            ..._content(
              sheetContext,
              colors,
              controller,
              fixed: fixed,
              fromLogo: fromLogo,
              toLogo: toLogo,
            ),
          ],
        ),
      ),
    ),
  ),
);

Widget _header(BuildContext context, SwapColors colors) => Row(
  children: [
    SvgPicture.asset(
      'assets/images/swap/quick_exchange.svg',
      colorFilter: ColorFilter.mode(swapAccentText, BlendMode.srcIn),
      width: 20,
      height: 20,
    ),
    const SizedBox(width: 6),
    Expanded(
      child: Text(
        tr(context).swap_quick_exchange,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: colors.text,
        ),
      ),
    ),
    InkWell(
      onTap: () => Navigator.of(context).pop(),
      customBorder: const CircleBorder(),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: colors.field, shape: BoxShape.circle),
        child: Icon(Icons.close, size: 16, color: colors.text),
      ),
    ),
  ],
);

List<Widget> _content(
  BuildContext context,
  SwapColors colors,
  SwapspaceOffersController controller, {
  required bool fixed,
  String? fromLogo,
  String? toLogo,
}) {
  final t = tr(context);
  final offer = bestOffer(controller.quotes(fixed: fixed));
  if (offer == null) {
    return [
      SizedBox(
        height: 200,
        child: Center(
          child: controller.loading
              ? const CircularProgressIndicator(color: swapGreen)
              : Text(
                  controller.error ?? t.swap_no_offers,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.muted),
                ),
        ),
      ),
    ];
  }
  final partner = controller.partnerFor(offer.partner);
  final from = (controller.from.name ?? '').toUpperCase();
  final to = (controller.to.name ?? '').toUpperCase();
  final rate = controller.amountValue > 0
      ? offer.toAmount / controller.amountValue
      : 0.0;
  final secondary = TextStyle(fontSize: 11, color: colors.muted);

  return [
    Text(t.swap_quick_subtitle, style: secondary),
    const SizedBox(height: 12),
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: swapAccentBorder.withAlpha(0x1A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: swapAccentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: swapLogo(partner?.icon, size: 28),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  partner?.name ?? offer.partner,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: swapAccentBorder.withAlpha(0x26),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  t.swap_top_rate,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: swapAccentText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(
                child: _amount(
                  colors,
                  label: t.youSend,
                  logo: fromLogo,
                  value: '${controller.amount} $from',
                  valueColor: colors.text,
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.chevron_right, size: 18, color: colors.muted),
              const SizedBox(width: 10),
              Flexible(
                child: _amount(
                  colors,
                  label: t.youGet,
                  logo: toLogo,
                  value:
                      '${offer.fixed ? '' : '≈ '}${coinAmount(offer.toAmount)} $to',
                  valueColor: swapAccentText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colors.border),
          _detail(
            colors,
            t.swap_rate_type,
            rateTypeLabel(context, offer.fixed),
          ),
          _detail(colors, t.exchangeRate, '1 $from ≈ ${coinAmount(rate)} $to'),
          if (offer.duration.isNotEmpty)
            _detail(
              colors,
              t.swap_estimated_time_label,
              t.swap_minutes(offer.duration.replaceAll('-', '–')),
            ),
          _detail(colors, t.swap_fees, t.swap_fees_included),
          _detail(
            colors,
            t.swap_rate_refresh,
            t.swap_refresh_seconds('${controller.secondsLeft}'),
            valueColor: swapAccentText,
          ),
        ],
      ),
    ),
    const SizedBox(height: 12),
    swapButton(
      colors,
      t.swap_continue,
      () => Navigator.of(context).pop(QuickExchangeChoice(offer: offer)),
      compact: true,
    ),
    const SizedBox(height: 12),
    swapButton(
      colors,
      t.swap_see_all_offers,
      () => Navigator.of(
        context,
      ).pop(const QuickExchangeChoice(seeAll: true)),
      outlined: true,
    ),
    const SizedBox(height: 12),
    Text(
      t.swap_next_add_address(to),
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10, color: colors.muted),
    ),
  ];
}

/// "You send" and "You get": a small label over the coin and amount.
Widget _amount(
  SwapColors colors, {
  required String label,
  required String? logo,
  required String value,
  required Color valueColor,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  mainAxisSize: MainAxisSize.min,
  children: [
    Text(label, style: TextStyle(fontSize: 10, color: colors.muted)),
    const SizedBox(height: 3),
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipOval(child: swapLogo(logo, size: 18)),
        const SizedBox(width: 5),
        Flexible(
          // Long amounts shrink instead of being cut off.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ),
      ],
    ),
  ],
);

Widget _detail(
  SwapColors colors,
  String label,
  String value, {
  Color? valueColor,
}) => Padding(
  padding: const EdgeInsets.only(top: 12),
  child: Row(
    children: [
      Text(label, style: TextStyle(fontSize: 11, color: colors.muted)),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: valueColor ?? colors.text,
          ),
        ),
      ),
    ],
  ),
);
