import 'dart:collection';

import 'package:mizanaa/widgets/alert_dialog.dart';
import 'package:mizanaa/models/category_item.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/utils/money.dart';
import 'package:mizanaa/widgets/custom_toast.dart';
import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/data/local/sqflite_services.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/services/exchange_rate_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_swipe_action_cell/core/cell.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:table_calendar/table_calendar.dart';

import 'dart:io' show Platform;

import 'package:mizanaa/models/input_model.dart';
import 'package:mizanaa/screens/transactions/edit.dart';
import 'package:mizanaa/screens/transactions/recurring_transactions.dart';

class Calendar extends StatelessWidget {
  const Calendar({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: blue1,
      appBar: AppBar(
        backgroundColor: blue3,
        title: Text(getTranslated(context, 'Calendar')!),
        actions: [
          IconButton(
            tooltip:
                getTranslated(context, 'Recurring transactions') ??
                'Recurring transactions',
            icon: const Icon(Icons.repeat),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RecurringTransactionsPage(),
              ),
            ),
          ),
        ],
      ),
      body: CalendarBody(),
    );
  }
}

class CalendarBody extends StatefulWidget {
  const CalendarBody({super.key});

  @override
  State<CalendarBody> createState() => _CalendarBodyState();
}

class _CalendarBodyState extends State<CalendarBody> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  RangeSelectionMode _rangeSelectionMode = RangeSelectionMode
      .toggledOff; // Can be toggled on/off by longpressing a date
  DateTime _focusedDay = DateTime.now(),
      today = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );
  DateTime? _selectedDay, _rangeStart, _rangeEnd;
  late Map<DateTime, List<InputModel>> transactions = {};
  late ValueNotifier<List<InputModel>> _selectedEvents;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  @override
  void dispose() {
    // _calendarController.dispose();
    super.dispose();
  }

  int getHashCode(DateTime key) {
    return key.day * 1000000 + key.month * 10000 + key.year;
  }

  /// Returns a list of [DateTime] objects from [first] to [last], inclusive.
  List<DateTime> daysInRange(DateTime first, DateTime last) {
    final dayCount = last.difference(first).inDays + 1;
    return List.generate(
      dayCount,
      (index) => DateTime.utc(first.year, first.month, first.day + index),
    );
  }

  Widget buildEvents(List<InputModel>? transactions) {
    Color colorCategory;
    if (transactions == null) {
      return Container();
    }
    List<CategoryItem> itemList = createItemList(
      transactions: transactions,
      forAnalysisPage: false,
      forSelectIconPage: false,
      isIncomeType: false,
    );
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemList.length,
      itemBuilder: (context, index) {
        colorCategory = transactions[index].type == 'Income'
            ? Colors.lightGreen
            : red;
        final displayedAmount = Money.display(
          transactions[index].amount ?? 0,
          transactions[index].currencyCode,
        );
        final isRtl =
            Directionality.of(context) ==
            TextDirection.rtl; // ignore: undefined_getter
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => Edit(
                  inputModel: transactions[index],
                  categoryIcon: iconData(itemList[index]),
                ),
              ),
            ).then((value) => setState(() {}));
          },
          child: SwipeActionCell(
            key: ObjectKey(transactions[index]),
            // performsFirstActionWithFullSwipe: true,
            trailingActions: <SwipeAction>[
              SwipeAction(
                title: getTranslated(context, 'Delete') ?? 'Delete',
                //setState makes handler experience lagging
                onTap: (CompletionHandler handler) {
                  Platform.isIOS
                      ? iosDialog(
                          context,
                          'Are you sure you want to delete this transaction?',
                          'Delete',
                          () {
                            DB.delete(transactions[index].id!);
                            setState(() {});
                            customToast(
                              context,
                              'Transaction has been deleted',
                            );
                          },
                        )
                      : androidDialog(
                          context,
                          'Are you sure you want to delete this transaction?',
                          'Delete',
                          () {
                            DB.delete(transactions[index].id!);
                            setState(() {});
                            customToast(
                              context,
                              'Transaction has been deleted',
                            );
                          },
                        );
                },
                color: red,
              ),
              SwipeAction(
                title: getTranslated(context, 'Add') ?? 'Add',
                onTap: (CompletionHandler handler) {
                  var model = transactions[index];
                  model.id = null;
                  DB.insert(model);
                  setState(() {});
                  customToast(context, 'Transaction has been updated');
                },
                color: const Color.fromRGBO(255, 183, 121, 1),
              ),
            ],
            child: Column(
              children: [
                Container(
                  color: white,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 9.h,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(iconData(itemList[index]), color: colorCategory),
                        Expanded(
                          flex: 4,
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: 15.w,
                              end: 10.w,
                            ),
                            child: Text(
                              getTranslated(context, itemList[index].text) ??
                                  itemList[index].text,
                              style: TextStyle(fontSize: 15.sp),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            '(${transactions[index].description})',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontStyle: FontStyle.italic,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Flexible(
                          flex: 4,
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: 10.w,
                              start: 7.w,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                displayedAmount.text,
                                style: GoogleFonts.aBeeZee(
                                  fontSize: displayedAmount.text.length > 15
                                      ? 16.sp
                                      : 17.sp,
                                ),
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                        Icon(
                          isRtl
                              ? Icons.arrow_back_ios
                              : Icons.arrow_forward_ios,
                          size: 15.5.sp,
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(
                  height: 0,
                  thickness: 0.25.h,
                  indent: 20.w,
                  color: grey,
                  // color: Color.fromRGBO(213, 215, 217, 1),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<InputModel>>(
      initialData: [],
      future: DB.inputModelList(),
      builder: (context, snapshot) {
        connectionUI(snapshot);
        Map<String, List<InputModel>> map = {};
        if (snapshot.data != null) {
          for (int i = 0; i < snapshot.data!.length; i++) {
            final transaction = snapshot.data![i];
            final date = DateFormat('dd/MM/yyyy')
                .tryParse(transaction.date ?? '');
            if (date == null) continue;
            final map1 = inputModel(transaction);

            void updateMapValue<K, V>(Map<K, List<V>> map, K key, V value) =>
                map.update(
                  key,
                  (list) => list..add(value),
                  ifAbsent: () => [value],
                );

            updateMapValue(map, DateFormat('dd/MM/yyyy').format(date), map1);
          }
          transactions = map.map(
            (key, value) =>
                MapEntry(DateFormat('dd/MM/yyyy').parse(key), value),
          );
        }

        late LinkedHashMap linkedHashedMapTransactions =
            LinkedHashMap<DateTime, List<InputModel>>(
              equals: isSameDay,
              hashCode: getHashCode,
            )..addAll(transactions);

        List<InputModel> transactionsForDay(DateTime? day) =>
            linkedHashedMapTransactions[day] ?? [];

        if (_selectedDay != null) {
          _selectedEvents = ValueNotifier(transactionsForDay(_selectedDay));
        }

        List<InputModel> getEventsForRange(DateTime start, DateTime end) {
          final days = daysInRange(start, end);

          return [for (final d in days) ...transactionsForDay(d)];
        }

        void onDaySelected(DateTime selectedDay, DateTime focusedDay) {
          if (!isSameDay(_selectedDay, selectedDay)) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
              _rangeStart = null; // Important to clean those
              _rangeEnd = null;
              _rangeSelectionMode = RangeSelectionMode.toggledOff;
            });
            _selectedEvents.value = transactionsForDay(selectedDay);
          }
        }

        void onRangeSelected(
          DateTime? start,
          DateTime? end,
          DateTime focusedDay,
        ) {
          setState(() {
            _selectedDay = null;
            _focusedDay = focusedDay;
            _rangeStart = start;
            _rangeEnd = end;
            _rangeSelectionMode = RangeSelectionMode.toggledOn;
            if (start != null && end != null) {
              _selectedEvents = ValueNotifier(getEventsForRange(start, end));
            } else if (start != null) {
              _selectedEvents = ValueNotifier(transactionsForDay(start));
            } else if (end != null) {
              _selectedEvents = ValueNotifier(transactionsForDay(end));
            }
          });
        }

        return ValueListenableBuilder<int>(
          valueListenable: ExchangeRateService.instance.ratesVersion,
          builder: (context, _, __) => SingleChildScrollView(
          child: Column(
            children: [
              TableCalendar<InputModel>(
                availableCalendarFormats: {
                  CalendarFormat.month: getTranslated(context, 'Month')!,
                  CalendarFormat.twoWeeks: getTranslated(context, '2 weeks')!,
                  CalendarFormat.week: getTranslated(context, 'Week')!,
                },
                locale: Localizations.localeOf(context).languageCode,
                // sixWeekMonthsEnforced: true,
                // shouldFillViewport: true,
                rowHeight: 44.h,
                daysOfWeekHeight: 19.h,
                firstDay: DateTime.utc(2000, 01, 01),
                lastDay: DateTime.utc(2050, 01, 01),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                rangeStartDay: _rangeStart,
                rangeEndDay: _rangeEnd,
                rangeSelectionMode: _rangeSelectionMode,
                eventLoader: transactionsForDay,
                startingDayOfWeek: StartingDayOfWeek.monday,
                calendarStyle: const CalendarStyle(
                  // weekendTextStyle:
                  // TextStyle().copyWith(color: Colors.blue[800]),
                ),

                headerStyle: HeaderStyle(
                  formatButtonTextStyle: TextStyle(fontSize: 12.sp),
                  formatButtonPadding: EdgeInsets.symmetric(
                    horizontal: 7.w,
                    vertical: 3.h,
                  ),
                  titleTextStyle: TextStyle(fontSize: 14.sp),
                  formatButtonDecoration: BoxDecoration(
                    boxShadow: const [BoxShadow()],
                    color: blue2,
                    borderRadius: BorderRadius.circular(25.r),
                  ),
                ),
                calendarBuilders: CalendarBuilders(
                  selectedBuilder: (context, date, _) {
                    final size = 38.w < (44.h - 4.h) ? 38.w : (44.h - 4.h);
                    return Container(
                      alignment: Alignment.center,
                      color: const Color.fromRGBO(255, 168, 68, 1),
                      width: size,
                      height: size,
                      child: Text(
                        '${date.day}',
                        style: TextStyle().copyWith(fontSize: 14.sp),
                      ),
                    );
                  },
                  todayBuilder: (context, date, _) {
                    final size = 38.w < (44.h - 4.h) ? 38.w : (44.h - 4.h);
                    return Container(
                      alignment: Alignment.center,
                      color: blue2,
                      width: size,
                      height: size,
                      child: Text(
                        '${date.day}',
                        style: TextStyle().copyWith(fontSize: 14.sp),
                      ),
                    );
                  },
                  markerBuilder: (context, date, events) {
                    if (events.isNotEmpty) {
                      return Positioned(
                        right: 1.w,
                        bottom: 1.h,
                        child: _buildEventsMarker(date, events),
                      );
                    }
                    return null;
                  },
                ),

                onDaySelected: onDaySelected,
                onRangeSelected: onRangeSelected,
                onFormatChanged: (format) {
                  if (_calendarFormat != format) {
                    setState(() {
                      _calendarFormat = format;
                    });
                  }
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
                pageJumpingEnabled: true,
              ),
              SizedBox(height: 4.h),
              const RateNotice(),
              ValueListenableBuilder<List<InputModel>>(
                valueListenable: _selectedEvents,
                builder: (context, value, _) {
                  return Column(children: [Balance(value), buildEvents(value)]);
                },
              ),
              SizedBox(height: 16.h),
            ],
          ),
        ),
        );
      },
    );
  }
}

Widget _buildEventsMarker(DateTime date, List events) {
  double width = events.length < 100 ? 18.w : 28.w;
  return AnimatedContainer(
    duration: const Duration(milliseconds: 100),
    decoration: BoxDecoration(
      shape: BoxShape.rectangle,
      color: Color.fromRGBO(67, 125, 229, 1),
    ),
    width: width,
    height: 18.0.h,
    child: Center(
      child: Text(
        '${events.length}',
        style: TextStyle().copyWith(color: white, fontSize: 13.0.sp),
      ),
    ),
  );
}

class Balance extends StatefulWidget {
  final List? events;
  const Balance(this.events, {super.key});
  @override
  State<Balance> createState() => _BalanceState();
}

class _BalanceState extends State<Balance> {
  @override
  Widget build(BuildContext context) {
    final incomeItems = <MoneyDisplay>[];
    final expenseItems = <MoneyDisplay>[];
    if (widget.events != null) {
      for (int i = 0; i < widget.events!.length; i++) {
        final event = widget.events![i];
        final display = Money.display(event.amount ?? 0, event.currencyCode);
        if (event.type == 'Income') {
          incomeItems.add(display);
        } else {
          expenseItems.add(display);
        }
      }
    }
    final income = Money.combine(incomeItems);
    final expense = Money.combine(expenseItems);
    final balance = income.rateAvailable && expense.rateAvailable
        ? Money.display(income.amount - expense.amount, null)
        : const MoneyDisplay(
            amount: 0,
            text: '—',
            numericText: '—',
            converted: false,
            rateAvailable: false,
            code: '—',
          );
    Widget summaryFrame(String type, MoneyDisplay display, color) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              getTranslated(context, type) ?? type,
              style: TextStyle(
                color: color,
                fontSize: 15.sp,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              display.text,
              style: GoogleFonts.aBeeZee(
                color: color,
                fontSize: 16.sp,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
    return Container(
      color: Colors.white54,
      constraints: BoxConstraints(minHeight: 69.h),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 10.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: summaryFrame('INCOME', income, Colors.lightGreen),
            ),
            SizedBox(width: 6.w),
            Expanded(child: summaryFrame('EXPENSE', expense, red)),
            SizedBox(width: 6.w),
            Expanded(
              child: summaryFrame('TOTAL BALANCE', balance, Colors.black),
            ),
          ],
        ),
      ),
    );
  }
}
