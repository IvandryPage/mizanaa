import 'dart:core';
import 'dart:io' show Platform;

import 'package:day_night_time_picker/day_night_time_picker.dart';
import 'package:mizanaa/widgets/alert_dialog.dart';
import 'package:mizanaa/widgets/app_bar.dart';
import 'package:mizanaa/models/category_item.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/widgets/custom_toast.dart';
import 'package:mizanaa/models/input_model.dart';
import 'package:mizanaa/utils/money.dart';
import 'package:mizanaa/widgets/keyboard.dart';
import 'package:mizanaa/widgets/transaction_form_actions.dart';
import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/data/local/sqflite_services.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/services/exchange_rate_service.dart';
import 'package:mizanaa/services/location_service.dart';
import 'package:mizanaa/services/place_service.dart';
import 'package:mizanaa/services/nearby_service.dart';
import 'package:flutter/material.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:provider/provider.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';

import 'package:mizanaa/state/provider.dart';
import 'package:mizanaa/screens/transactions/expense_category.dart';
import 'package:mizanaa/screens/transactions/income_category.dart';

late CategoryItem defaultCategory;
var selectedTime = Time.fromTimeOfDay(TimeOfDay.now(), 0);
var selectedDate = DateTime.now();
InputModel model = InputModel();
PanelController _pc = PanelController();
late TextEditingController _amountController;
FocusNode? amountFocusNode, descriptionFocusNode;
String? _originalAmountText;

class AddInput extends StatefulWidget {
  const AddInput({super.key});

  @override
  State<AddInput> createState() => _AddInputState();
}

class _AddInputState extends State<AddInput> {
  static final _formKey1 = GlobalKey<FormState>(debugLabel: '_formKey1'),
      _formKey2 = GlobalKey<FormState>(debugLabel: '_formKey2');

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScopeNode currentFocus = FocusScope.of(context);
        if (!currentFocus.hasFocus || !currentFocus.hasPrimaryFocus) {
          currentFocus.unfocus();
          if (_pc.isPanelOpen) {
            _pc.close();
          }
        }
      },
      child: DefaultTabController(
        initialIndex: 0,
        length: 2,
        child: Scaffold(
          backgroundColor: blue1,
          appBar: InExAppBar(true),
          body:
              // ChangeNotifierProvider<ChangeModelType>(
              //     create: (context) => ChangeModelType(),
              //     child:
              PanelForKeyboard(
                TabBarView(
                  children: [
                    AddEditInput(type: 'Expense', formKey: _formKey2),
                    AddEditInput(type: 'Income', formKey: _formKey1),
                  ],
                ),
              ),
        ),
      ),
    )
    // )
    ;
  }
}

class PanelForKeyboard extends StatelessWidget {
  const PanelForKeyboard(this.body, {super.key});
  final Widget body;
  void _insertText(String myText) {
    final text = _amountController.text;
    TextSelection textSelection = _amountController.selection;
    String newText = text.replaceRange(
      textSelection.start,
      textSelection.end,
      myText,
    );
    if (newText.length > 13) {
      newText = newText.substring(0, 13);
    }
    // if input starts to have '.' => Don't need to reformat
    if (newText.contains('.')) {
      String fractionalNumber = newText.split('.').last;
      // input can not have more than 2 numbers after a decimal point
      if (fractionalNumber.length > 2) {
        String wholeNumber = newText.split('.').first;
        newText = '$wholeNumber.${fractionalNumber.substring(0, 2)}';
      }

      if (newText.substring(newText.length - 1) == '.') {
        // input can not have more than 1 dot
        if ('.'.allMatches(newText).length == 2) {
          newText = newText.substring(0, newText.length - 1);
        }
      }
      _amountController.text = newText;
    } else {
      _amountController.text = format(
        double.parse(newText.replaceAll(',', '')),
      );
    }

    //define text input and cursor position
    textSelection = TextSelection.fromPosition(
      TextPosition(offset: _amountController.text.length),
    );
    _amountController.selection = textSelection;
  }

  void _backspace() {
    final text = _amountController.text;
    TextSelection textSelection = _amountController.selection;

    // The cursor is at the beginning.
    if (textSelection.start == 0) {
      return;
    }

    final selectionLength = textSelection.end - textSelection.start;
    // There is a selection.
    if (selectionLength > 0) {
      final newText = text.replaceRange(
        textSelection.start,
        textSelection.end,
        '',
      );
      // if users delete all input or if input has '.'
      // => Don't need to reformat when deleting
      if (newText == '' || newText.contains('.')) {
        _amountController.text = newText;
      } else {
        _amountController.text = format(
          double.parse(newText.replaceAll(',', '')),
        );
      }

      textSelection = TextSelection.fromPosition(
        TextPosition(offset: _amountController.text.length),
      );
      _amountController.selection = textSelection;
      return;
    }

    // Delete the previous character
    final previousCodeUnit = text.codeUnitAt(textSelection.start - 1);
    final offset = _isUtf16Surrogate(previousCodeUnit) ? 2 : 1;
    final newStart = textSelection.start - offset;
    final newEnd = textSelection.start;
    final newText = text.replaceRange(newStart, newEnd, '');
    if (newText == '' || newText.contains('.')) {
      _amountController.text = newText;
    } else {
      _amountController.text = format(
        double.parse(newText.replaceAll(',', '')),
      );
    }
    textSelection = TextSelection.fromPosition(
      TextPosition(offset: _amountController.text.length),
    );
    _amountController.selection = textSelection;
  }

  bool _isUtf16Surrogate(int value) {
    return value & 0xF800 == 0xD800;
  }

  @override
  Widget build(BuildContext context) {
    return SlidingUpPanel(
      controller: _pc,
      minHeight: 0,
      maxHeight: 300.h,
      parallaxEnabled: true,
      isDraggable: false,
      panelSnapping: true,
      panel: CustomKeyboard(
        panelController: _pc,
        mainFocus: amountFocusNode,
        nextFocus: descriptionFocusNode,
        onTextInput: (myText) {
          _insertText(myText);
        },
        onBackspace: () {
          _backspace();
        },
        page: model.type == 'Income'
            // Provider.of<ChangeModelType>(context).modelType == 'Income'
            ? IncomeCategory()
            : ExpenseCategory(),
      ),
      body: body,
    );
  }
}

class AddEditInput extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final InputModel? inputModel;
  final String? type;
  final IconData? categoryIcon;
  const AddEditInput({
    super.key,
    required this.formKey,
    this.inputModel,
    this.type,
    this.categoryIcon,
  });
  @override
  Widget build(BuildContext context) {
    if (inputModel != null) {
      model = inputModel!;
      defaultCategory = categoryItem(
        categoryIcon!,
        categoryKey(model.category),
        id: model.categoryId,
      );
      // Provider.of<ChangeModelType>(context, listen: false)
      //     .changeModelType(this.inputModel!.type!);
    } else {
      model = InputModel(type: type);
      defaultCategory = categoryItem(
        Icons.category_outlined,
        uncategorizedCategoryKey,
      );
      // Provider.of<ChangeModelType>(context, listen: false)
      //     .changeModelType(this.type!);
    }
    return ChangeNotifierProvider<ChangeCategoryA>(
      create: (context) => ChangeCategoryA(),
      child: ListView(
        children: [
          AmountCard(),
          SizedBox(height: 16.h),
          Container(
            decoration: BoxDecoration(
              color: white,
              border: Border.all(color: grey, width: 0.6.w),
            ),
            child: Column(
              children: [
                CategoryCard(),
                DescriptionCard(),
                DateCard(),
                if (sharedPrefs.isLocationSuggestionsEnabled)
                  const LocationCard(),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 32.h),
            child: inputModel != null
                ? SaveAndDeleteButton(
                    saveAndDeleteInput: true,
                    formKey: formKey,
                  )
                : SaveButton(true, null, true),
          ),
        ],
      ),
    );
  }
}

class AmountCard extends StatefulWidget {
  const AmountCard({super.key});

  @override
  State<AmountCard> createState() => _AmountCardState();
}

class _AmountCardState extends State<AmountCard> {
  @override
  void initState() {
    super.initState();
    amountFocusNode = FocusNode();
    _amountController = TextEditingController(
      text: model.id == null ? '' : format(model.amount ?? 0),
    );
    _originalAmountText = _amountController.text;
  }
  // @override
  // void dispose(){
  //   amountFocusNode!.dispose();
  //   super.dispose();
  // }

  @override
  Widget build(BuildContext context) {
    Color colorMain = model.type == 'Income' ? green : red;
    return Container(
      decoration: BoxDecoration(
        color: white,
        border: Border(
          bottom: BorderSide(color: grey, width: 0.6.h),
        ),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: 12.h,
          bottom: 18.h,
          end: 16.w,
          start: 16.w,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${getTranslated(context, 'Amount')}',
              style: TextStyle(fontSize: AppTextSize.body),
            ),
            TextFormField(
              controller: _amountController,
              readOnly: true,
              showCursor: true,
              maxLines: null,
              minLines: 1,
              // maxLength: ,
              // inputFormatters: [
              //   FilteringTextInputFormatter.allow(
              //       RegExp(r'^\d*(.?|,?)\d{0,2}')),
              // ],
              onTap: () => _pc.open(),
              cursorColor: colorMain,
              style: GoogleFonts.aBeeZee(
                color: colorMain,
                fontSize: AppTextSize.amount,
                fontWeight: FontWeight.bold,
              ),
              focusNode: amountFocusNode,
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: GoogleFonts.aBeeZee(
                  color: colorMain,
                  fontSize: AppTextSize.amount,
                  fontWeight: FontWeight.bold,
                ),
                icon: Padding(
                  padding: EdgeInsetsDirectional.only(end: 5.w),
                  child: Icon(
                    Icons.monetization_on,
                    size: 34.sp,
                    color: colorMain,
                  ),
                ),
                suffixIcon: _amountController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, size: 24.sp),
                        onPressed: () {
                          _amountController.clear();
                        },
                      )
                    : SizedBox(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryCard extends StatefulWidget {
  const CategoryCard({super.key});

  @override
  State<CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<CategoryCard> {
  @override
  Widget build(BuildContext context) {
    return Consumer<ChangeCategoryA>(
      builder: (_, changeCategoryA, _) {
        changeCategoryA.categoryItemA ??= defaultCategory;
        var categoryItem = changeCategoryA.categoryItemA;
        model.category = categoryItem!.text;
        model.categoryId = categoryItem.id;
        return GestureDetector(
          onTap: () async {
            if (_pc.isPanelOpen) {
              _pc.close();
            }
            CategoryItem newCategoryItem = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => model.type == 'Income'
                    ? IncomeCategory()
                    : ExpenseCategory(),
              ),
            );
            changeCategoryA.changeCategory(newCategoryItem);
          },
          child: Column(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: 16.w,
                  end: 16.w,
                  top: 12.h,
                  bottom: 12.h,
                ),
                child: Row(
                  children: [
                    Icon(
                      iconData(categoryItem),
                      size: 30.sp,
                      color: model.type == 'Income' ? green : red,
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(start: 16.w),
                        child: Text(
                          getTranslated(context, categoryItem.text) ??
                              categoryItem.text,
                          style: TextStyle(
                            fontSize: AppTextSize.bodyLarge,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    // Spacer(),
                    Icon(Icons.arrow_forward_ios_outlined, size: 20.sp),
                  ],
                ),
              ),
              Divider(height: 0, thickness: 0.25.w, color: grey, indent: 85.w),
            ],
          ),
        );
      },
    );
  }
}

class DescriptionCard extends StatefulWidget {
  const DescriptionCard({super.key});

  @override
  State<DescriptionCard> createState() => _DescriptionCardState();
}

class _DescriptionCardState extends State<DescriptionCard> {
  static late TextEditingController descriptionController;

  @override
  void initState() {
    super.initState();
    descriptionFocusNode = FocusNode();
    descriptionController = TextEditingController(
      text: model.description ?? '',
    );
  }

  // @override
  // void dispose(){
  //   descriptionFocusNode!.dispose();
  //   super.dispose();
  // }

  @override
  Widget build(BuildContext context) {
    return KeyboardActions(
      enabled: true,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.5.h),
            child: TextFormField(
              controller: descriptionController,
              maxLines: null,
              minLines: 1,
              keyboardType: TextInputType.multiline,
              keyboardAppearance: Brightness.light,
              // maxLength: ,
              onTap: () {
                if (_pc.isPanelOpen) {
                  _pc.close();
                }
              },
              cursorColor: blue1,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(fontSize: AppTextSize.subtitle),
              focusNode: descriptionFocusNode,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: getTranslated(context, 'Description'),
                hintStyle: GoogleFonts.cousine(
                  fontSize: AppTextSize.title,
                  fontStyle: FontStyle.italic,
                ),
                suffixIcon: descriptionController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, size: 20.sp),
                        onPressed: () {
                          descriptionController.clear();
                        },
                      )
                    : SizedBox(),
                icon: Padding(
                  padding: EdgeInsets.only(right: 15.w),
                  child: Icon(
                    Icons.description_outlined,
                    size: 40.sp,
                    color: Colors.blueGrey,
                  ),
                ),
              ),
            ),
          ),
          Divider(height: 0, thickness: 0.25.w, color: grey, indent: 85.w),
        ],
      ),
    );
  }
}

class DateCard extends StatefulWidget {
  const DateCard({super.key});
  @override
  State<DateCard> createState() => _DateCardState();
}

class _DateCardState extends State<DateCard> {
  @override
  Widget build(BuildContext context) {
    if (model.date == null) {
      model.date = DateFormat('dd/MM/yyyy').format(selectedDate);
      model.time = selectedTime.format(context);
    }
    return Padding(
      padding: EdgeInsets.only(
        left: 20.w,
        right: 20.w,
        top: 17.5.h,
        bottom: 19.h,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (_pc.isPanelOpen) {
                _pc.close();
              }
              showDatePicker(
                context: context,
                firstDate: DateTime(1990, 1, 1),
                lastDate: DateTime(2050, 12, 31),
                initialDate: DateFormat('dd/MM/yyyy').parse(model.date!),
              ).then((value) {
                if (value != null) {
                  setState(() {
                    selectedDate = value;
                    model.date = DateFormat('dd/MM/yyyy').format(value);
                  });
                }
              });
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.only(right: 30.w),
                  child: Icon(Icons.event, size: 40.sp, color: Colors.blue),
                ),
                Text(
                  DateFormat(sharedPrefs.dateFormat)
                      .format(DateFormat('dd/MM/yyyy').parse(model.date!)),
                  style: GoogleFonts.aBeeZee(fontSize: AppTextSize.title),
                ),
              ],
            ),
          ),
          Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              if (_pc.isPanelOpen) {
                _pc.close();
              }
              Navigator.of(context).push(
                showPicker(
                  cancelText: getTranslated(context, 'Cancel') ?? 'Cancel',
                  okText: getTranslated(context, 'Ok') ?? 'Ok',
                  unselectedColor: grey,
                  dialogInsetPadding: EdgeInsets.symmetric(
                    horizontal: 50.w,
                    vertical: 30.0.h,
                  ),
                  elevation: 12,
                  context: context,
                  value: selectedTime,
                  is24HrFormat: true,
                  onChange: (value) => setState(() {
                    selectedTime = value;
                    model.time = value.format(context);
                  }),
                ),
              );
            },
            child: Text(
              model.time!,
              style: GoogleFonts.aBeeZee(fontSize: AppTextSize.title),
            ),
          ),
        ],
      ),
    );
  }
}

void _applyRateMetadata(InputModel model) {
  final storedCode = model.currencyCode;
  final sourceCode = (storedCode == null || storedCode.trim().isEmpty)
      ? Money.currentCurrencyCode()
      : storedCode;
  final rate = ExchangeRateService.instance.rateBetween(sourceCode, 'USD');
  if (rate != null) {
    model.exchangeRate = rate;
    model.baseAmount = (model.amount ?? 0) * rate;
    model.rateDate = ExchangeRateService.instance.rateAsOfLabel;
    model.rateSource = 'open.er-api.com';
  } else {
    model.exchangeRate = null;
    model.baseAmount = null;
    model.rateDate = null;
    model.rateSource = null;
  }
}

Future<void> saveInputFunc(BuildContext context, bool saveFunction) async {
  final enteredAmount = _amountController.text.isEmpty
      ? 0.0
      : double.parse(_amountController.text.replaceAll(',', ''));
  final appCurrencyCode = Money.currentCurrencyCode();
  model.description = _DescriptionCardState.descriptionController.text;

  if (saveFunction) {
    model.amount = enteredAmount;
    model.currencyCode = appCurrencyCode;
    _applyRateMetadata(model);
    DB.insert(model);
    final savedType = model.type;
    model = InputModel(type: savedType);
    _amountController.clear();
    if (_DescriptionCardState.descriptionController.text.isNotEmpty) {
      _DescriptionCardState.descriptionController.clear();
    }
    customToast(context, 'Data has been saved');
  } else {
    InputModel? original;
    if (model.id != null && _amountController.text == _originalAmountText) {
      final rows = await DB.inputModelList();
      for (final row in rows) {
        if (row.id == model.id) {
          original = row;
          break;
        }
      }
    }

    final target = original ?? model;
    if (original != null) {
      original.type = model.type;
      original.category = model.category;
      original.categoryId = model.categoryId;
      original.description = model.description;
      original.date = model.date;
      original.time = model.time;
      original.latitude = model.latitude;
      original.longitude = model.longitude;
      original.placeName = model.placeName;
      original.placeId = model.placeId;
      original.color = model.color;
    } else {
      model.amount = enteredAmount;
      model.currencyCode = appCurrencyCode;
      _applyRateMetadata(model);
    }

    await DB.update(target);
    Navigator.pop(context);
    customToast(
      context,
      getTranslated(context, 'Transaction has been updated') ??
          'Transaction has been updated',
    );
  }
}

Future<void> deleteInputFunction(BuildContext context) async {
  void onDeletion() {
    DB.delete(model.id!);
    Navigator.pop(context);
    customToast(context, 'Transaction has been deleted');
  }

  Platform.isIOS
      ? await iosDialog(
          context,
          'Are you sure you want to delete this transaction?',
          'Delete',
          onDeletion,
        )
      : await androidDialog(
          context,
          'Are you sure you want to delete this transaction?',
          'Delete',
          onDeletion,
        );
}

class LocationCard extends StatefulWidget {
  const LocationCard({super.key});

  @override
  State<LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends State<LocationCard> {
  bool _loading = false;
  final TextEditingController _placeController = TextEditingController();
  List<PlaceSuggestion> _suggestions = [];
  String? _suggestedCategory;

  @override
  void initState() {
    super.initState();
    _placeController.text = model.placeName ?? '';
  }

  @override
  void dispose() {
    _placeController.dispose();
    super.dispose();
  }

  Future<void> _showRationale() async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(getTranslated(ctx, 'Rationale') ?? 'Rationale'),
        content: Text(
          getTranslated(ctx, 'Use my location to find nearby places') ?? 'Use my location to find nearby places\n\nCoordinates are sent to OpenStreetMap services (Nominatim and Overpass) to find the place name',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(getTranslated(ctx, 'Cancel') ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(getTranslated(ctx, 'Continue') ?? 'Continue'),
          ),
        ],
      ),
    );
  }

  Future<void> _useLocation() async {
    if (_loading) return;
    setState(() {
      _loading = true;
    });
    await _showRationale();
    final res = await LocationService.instance.getCurrentLocation(
      timeout: const Duration(seconds: 8),
    );
    if (!mounted) return;
    if (res.state != LocationServiceState.success ||
        res.latitude == null ||
        res.longitude == null) {
      String msg =
          getTranslated(context, 'Location request timed out') ??
          'Location request timed out';
      if (res.state == LocationServiceState.servicesDisabled) {
        msg =
            getTranslated(context, 'Location services are disabled') ??
            'Location services are disabled';
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              getTranslated(ctx, 'Location services are disabled') ??
                  'Location services are disabled',
            ),
            content: Text(''),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(getTranslated(ctx, 'Cancel') ?? 'Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  getTranslated(ctx, 'Open location settings') ??
                      'Open location settings',
                ),
              ),
            ],
          ),
        );
        if (go == true) {
          await LocationService.instance.openLocationSettings();
        }
      } else if (res.state == LocationServiceState.permissionDenied) {
        msg =
            getTranslated(context, 'Location permission denied') ??
            'Location permission denied';
        final retry = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              getTranslated(ctx, 'Location permission denied') ??
                  'Location permission denied',
            ),
            content: Text(''),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(getTranslated(ctx, 'Cancel') ?? 'Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(getTranslated(ctx, 'Retry') ?? 'Retry'),
              ),
            ],
          ),
        );
        if (retry == true) {
          setState(() {
            _loading = false;
          });
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(msg)));
          }
          return;
        }
      } else if (res.state == LocationServiceState.permissionDeniedForever) {
        msg =
            getTranslated(context, 'Location permission permanently denied') ??
            'Location permission permanently denied';
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              getTranslated(ctx, 'Location permission permanently denied') ??
                  'Location permission permanently denied',
            ),
            content: Text(''),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(getTranslated(ctx, 'Cancel') ?? 'Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  getTranslated(ctx, 'Open app settings') ??
                      'Open app settings',
                ),
              ),
            ],
          ),
        );
        if (go == true) {
          await LocationService.instance.openAppSettings();
        }
      }
      setState(() {
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }

    model.latitude = res.latitude;
    model.longitude = res.longitude;
    final locale = Localizations.localeOf(context).languageCode;
    final label = await PlaceService.instance.reverseGeocode(
      lat: res.latitude!,
      lng: res.longitude!,
      acceptLanguage: locale,
    );
    if (label != null && label.isNotEmpty) {
      model.placeName = label;
      _placeController.text = label;
    }

    try {
      final provider = OverpassPlaceSuggestionProvider();
      final nearby = await provider.nearby(res.latitude!, res.longitude!);
      if (!mounted) return;
      setState(() {
        _suggestions = nearby;
      });
      if (_suggestions.isNotEmpty) {
        final cat = suggestCategory(_suggestions.first.tags);
        if (cat != null) {
          setState(() {
            _suggestedCategory = cat;
          });
        }
      }
    } catch (_) {}

    setState(() {
      _loading = false;
    });
  }

  void _applySuggestion(PlaceSuggestion s) {
    model.placeName = s.name;
    _placeController.text = s.name;
    final cat = suggestCategory(s.tags);
    if (cat != null) {
      setState(() {
        _suggestedCategory = cat;
      });
    }
    setState(() {});
  }

  void _applySuggestedCategory() {
    if (_suggestedCategory != null && _suggestedCategory!.isNotEmpty) {
      Provider.of<ChangeCategoryA>(
        context,
        listen: false,
      ).changeCategoryByName(_suggestedCategory!);
      model.category = _suggestedCategory;
      defaultCategory = categoryItem(
        Icons.category_outlined,
        _suggestedCategory!,
      );
    }
  }

  void _removeLocation() {
    model.placeName = null;
    model.latitude = null;
    model.longitude = null;
    _placeController.clear();
    setState(() {
      _suggestions = [];
      _suggestedCategory = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 0, thickness: 0.25.w, color: grey, indent: 85.w),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
          child: Row(
            children: [
              Icon(Icons.location_on, size: 40.sp, color: Colors.blueGrey),
              SizedBox(width: 31.w),
              Expanded(
                child: Text(
                  getTranslated(context, 'Location') ?? 'Location',
                  style: TextStyle(
                    fontSize: AppTextSize.title,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: _loading ? null : _useLocation,
                child: Row(
                  children: [
                    if (_loading) ...[
                      SizedBox(
                        width: 16.w,
                        height: 16.h,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 6.w),
                    ],
                    Text(
                      getTranslated(context, 'Use my location') ??
                          'Use my location',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: TextField(
            controller: _placeController,
            decoration: InputDecoration(
              hintText: getTranslated(context, 'Place name') ?? 'Place name',
              isDense: true,
            ),
            onChanged: (v) {
              model.placeName = v.isEmpty ? null : v;
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
          child: Wrap(
            spacing: 6.w,
            runSpacing: 4.h,
            children: [
              if (model.placeName != null && model.placeName!.isNotEmpty)
                ActionChip(
                  label: Text(model.placeName ?? ''),
                  onPressed: () => _applySuggestion(
                    PlaceSuggestion(
                      name: model.placeName ?? '',
                      distanceMeters: 0,
                      tags: {},
                    ),
                  ),
                ),
              ..._suggestions.map(
                (s) => ActionChip(
                  label: Text(s.name),
                  onPressed: () => _applySuggestion(s),
                ),
              ),
            ],
          ),
        ),
        if (_suggestedCategory != null && _suggestedCategory!.isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 2.h),
            child: ActionChip(
              label: Text(
                '${getTranslated(context, 'Suggested:') ?? 'Suggested:'} $_suggestedCategory',
              ),
              onPressed: _applySuggestedCategory,
            ),
          ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 4.h),
          child: Row(
            children: [
              TextButton(
                onPressed: _removeLocation,
                child: Text(
                  getTranslated(context, 'Remove location') ??
                      'Remove location',
                ),
              ),
            ],
          ),
        ),
        if (_suggestions.isNotEmpty || model.latitude != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 4.h),
            child: Text(
              getTranslated(context, '© OpenStreetMap contributors') ??
                  '© OpenStreetMap contributors',
              style: TextStyle(fontSize: AppTextSize.micro, color: Colors.grey),
            ),
          ),
        SizedBox(height: 10.h),
      ],
    );
  }
}
