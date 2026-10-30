import 'package:mizanaa/screens/transactions/parent_category.dart';
import 'package:mizanaa/widgets/app_bar.dart';
import 'package:mizanaa/models/category_item.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/widgets/transaction_form_actions.dart';
import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/state/provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:mizanaa/screens/transactions/select_icon.dart';

class AddCategory extends StatelessWidget {
  final BuildContext? contextEx, contextExEdit, contextInEdit, contextIn;
  final String type, appBarTitle;
  final String? categoryName, description, categoryId;
  final IconData? categoryIcon;
  final CategoryItem? parentItem;
  static final _formKey4 = GlobalKey<FormState>(debugLabel: '_formKey4'),
      _formKey5 = GlobalKey<FormState>(debugLabel: '_formKey5');
  const AddCategory({
    super.key,
    this.contextExEdit,
    this.contextEx,
    this.contextInEdit,
    this.contextIn,
    required this.type,
    required this.appBarTitle,
    this.categoryName,
    this.categoryIcon,
    this.categoryId,
    this.parentItem,
    this.description,
  });

  void unFocusNode(BuildContext context) {
    FocusScopeNode currentFocus = FocusScope.of(context);
    if (!currentFocus.hasPrimaryFocus) {
      currentFocus.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        unFocusNode(context);
      },
      child: Scaffold(
        backgroundColor: blue1,
        appBar: BasicAppBar(appBarTitle),
        body: Form(
          key: type == 'Income' ? _formKey4 : _formKey5,
          child: ChangeNotifierProvider<ChangeCategory>(
            create: (context) => ChangeCategory(),
            child: ListView(
              children: [
                CategoryName(
                  type,
                  categoryName == null
                      ? null
                      : getTranslated(context, categoryName!) ?? categoryName,
                  categoryIcon,
                ),
                // Hide ParentCategoryCard when either type is Income or users press on parent category
                // Fix this? why not (this.categoryName == null && this.parentCategory != null)
                type == 'Income' || (categoryName != null && parentItem == null)
                    ? SizedBox()
                    : ParentCategoryCard(parentItem),
                SizedBox(height: 20.h),
                Description(description),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 90.h),
                  child: Save(
                    formKey: type == 'Income' ? _formKey4 : _formKey5,
                    contextEx: contextEx,
                    contextExEdit: contextExEdit,
                    contextIn: contextIn,
                    contextInEdit: contextInEdit,
                    categoryName: categoryName,
                    categoryIcon: categoryIcon,
                    categoryId: categoryId,
                    parentItem: parentItem,
                    description: description,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CategoryName extends StatefulWidget {
  final String type;
  final String? categoryName;
  final IconData? categoryIcon;
  const CategoryName(
    this.type,
    this.categoryName,
    this.categoryIcon, {
    super.key,
  });
  @override
  State<CategoryName> createState() => _CategoryNameState();
}

class _CategoryNameState extends State<CategoryName> {
  // late final FocusNode categoryNameFocusNode;
  static late TextEditingController categoryNameController;
  final FocusNode categoryNameFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // categoryNameFocusNode = FocusNode();
    categoryNameController = TextEditingController(
      text: widget.categoryName ?? '',
    );
  }

  // @override
  // void dispose() {
  //   categoryNameFocusNode.dispose();
  //   super.dispose();
  // }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 7,
      child: Padding(
        padding: EdgeInsets.only(left: 10.w, top: 8.h, bottom: 8.h),
        child: TextFormField(
          controller: categoryNameController,
          focusNode: categoryNameFocusNode,
          onChanged: (value) => {},
          maxLines: null,
          cursorColor: blue1,
          textCapitalization: TextCapitalization.sentences,
          style: TextStyle(
            fontSize: AppTextSize.title,
            fontWeight: FontWeight.bold,
          ),
          validator: (categoryNameInput) {
            categoryNameInput = categoryNameInput!.trim();
            if (categoryNameInput.isEmpty) {
              return getTranslated(context, 'Please fill a category name');
            } else {
              bool isIdenticalCategory() {
                if (widget.type == 'Income') {
                  for (CategoryItem incomeItem in sharedPrefs.getItems(
                    'income items',
                  )) {
                    if (categoryNameInput == incomeItem.text) {
                      return true;
                    }
                  }
                } else {
                  List<CategoryItem> expenseItems = [];
                  for (var parentExpenseItem
                      in sharedPrefs.getAllExpenseItemsLists()) {
                    for (var expenseItem in parentExpenseItem) {
                      expenseItems.add(expenseItem);
                    }
                  }
                  for (CategoryItem expenseItem in expenseItems) {
                    if (categoryNameInput == expenseItem.text) {
                      return true;
                    }
                  }
                }
                return false;
              }

              // Show an error if users want to edit to or add an existing category
              if ((categoryNameInput != widget.categoryName) &&
                  (isIdenticalCategory())) {
                return getTranslated(context, 'Category already exists');
              }
            }
            return null;
          },
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: getTranslated(context, 'Category name'),
            hintStyle: TextStyle(
              fontSize: AppTextSize.title,
              color: grey,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.normal,
            ),
            suffixIcon: categoryNameController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear),
                    onPressed: () {
                      categoryNameController.clear();
                    },
                  )
                : SizedBox(),
            icon: Selector<ChangeCategory, IconData?>(
              selector: (_, provider) => provider.selectedCategoryIcon,
              builder: (context, selectedCategoryIcon, child) {
                return GestureDetector(
                  onTap: () async {
                    IconData? selectedIcon =
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SelectIcon(widget.type),
                          ),
                        ) ??
                        selectedCategoryIcon;

                    context.read<ChangeCategory>().changeCategoryIcon(
                      selectedIcon,
                    );
                  },
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 20.r,
                        backgroundColor: Color.fromRGBO(215, 223, 231, 1),
                        child: Icon(
                          selectedCategoryIcon ??
                              widget.categoryIcon ??
                              Icons.category_outlined,
                          size: 25.sp,
                          color: widget.type == 'Income' ? green : red,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'select icon',
                        style: TextStyle(
                          fontSize: AppTextSize.micro,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class ParentCategoryCard extends StatefulWidget {
  final CategoryItem? parentItem;
  const ParentCategoryCard(this.parentItem, {super.key});
  @override
  State<ParentCategoryCard> createState() => _ParentCategoryCardState();
}

class _ParentCategoryCardState extends State<ParentCategoryCard> {
  @override
  Widget build(BuildContext context) {
    return Selector<ChangeCategory, CategoryItem?>(
      selector: (_, provider) => provider.parentItem,
      builder: (context, selectedParentItem, child) {
        selectedParentItem ??=
            widget.parentItem ??
            categoryItem(
              Icons.category_outlined,
              getTranslated(context, 'Parent category')!,
            );
        context.read<ChangeCategory>().parentItem = selectedParentItem;
        return GestureDetector(
          onTap: () async {
            CategoryItem newParentItem = await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ParentCategoryList()),
            );
            context.read<ChangeCategory>().changeParentItem(newParentItem);
          },
          child: Card(
            elevation: 7,
            child: Padding(
              padding: EdgeInsets.only(left: 18.w, top: 6.h, bottom: 6.h),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20.r,
                    backgroundColor: Color.fromRGBO(215, 223, 231, 1),
                    child: Icon(
                      iconData(selectedParentItem),
                      size: 25.sp,
                      color: red,
                    ),
                  ),
                  SizedBox(width: 28.w),
                  Text(
                    getTranslated(context, selectedParentItem.text) ??
                        selectedParentItem.text,
                    style:
                        selectedParentItem.text ==
                            getTranslated(context, 'Parent category')!
                        ? TextStyle(
                            fontSize: AppTextSize.title,
                            color: grey,
                            fontStyle: FontStyle.italic,
                          )
                        : TextStyle(
                            fontSize: AppTextSize.title,
                            color: red,
                            fontWeight: FontWeight.bold,
                          ),
                  ),
                  Spacer(),
                  Icon(Icons.arrow_forward_ios, size: 22.sp),
                  SizedBox(width: 10.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class Description extends StatefulWidget {
  final String? description;
  const Description(this.description, {super.key});
  @override
  State<Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<Description> {
  final FocusNode descriptionFocusNode = FocusNode();
  static late TextEditingController descriptionController;

  @override
  void initState() {
    super.initState();
    descriptionController = TextEditingController(
      text: widget.description ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 7,
      child: SizedBox(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 6.h),
          child: TextFormField(
            controller: descriptionController,
            focusNode: descriptionFocusNode,
            maxLines: null,
            minLines: 1,
            cursorColor: blue1,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(fontSize: AppTextSize.title),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: getTranslated(context, 'Description') ?? 'Description',
              hintStyle: GoogleFonts.cousine(
                fontSize: AppTextSize.title,
                fontStyle: FontStyle.italic,
              ),
              suffixIcon: descriptionController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear),
                      onPressed: () {
                        descriptionController.clear();
                      },
                    )
                  : SizedBox(),
              icon: Padding(
                padding: EdgeInsets.only(right: 10.w),
                child: Icon(
                  Icons.description_outlined,
                  size: 35.sp,
                  color: Colors.blueGrey,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Save extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final BuildContext? contextEx, contextExEdit, contextIn, contextInEdit;
  final String? categoryName, description, categoryId;
  final IconData? categoryIcon;
  final CategoryItem? parentItem;
  const Save({
    super.key,
    required this.formKey,
    this.contextEx,
    this.contextExEdit,
    this.contextIn,
    this.contextInEdit,
    this.categoryName,
    this.categoryIcon,
    this.categoryId,
    this.parentItem,
    this.description,
  });

  @override
  State<Save> createState() => _SaveState();
}

class _SaveState extends State<Save> {
  @override
  Widget build(BuildContext context) {
    void saveCategoryFunction() {
      if (!widget.formKey.currentState!.validate()) {
        return;
      }

      final finalDescription = _DescriptionState.descriptionController.text
          .trim();
      final finalCategoryName = _CategoryNameState.categoryNameController.text
          .trim();
      final finalCategoryIcon = Provider.of<ChangeCategory>(
        context,
        listen: false,
      ).selectedCategoryIcon;
      final translatedOriginalName = widget.categoryName == null
          ? null
          : getTranslated(context, widget.categoryName!);
      final categoryNameChanged =
          widget.categoryName != null &&
          finalCategoryName != widget.categoryName &&
          finalCategoryName != translatedOriginalName;
      final effectiveCategoryName = categoryNameChanged
          ? finalCategoryName
          : widget.categoryName ?? finalCategoryName;

      CategoryItem buildCategory(IconData icon, {bool isParent = false}) =>
          categoryItem(
            icon,
            effectiveCategoryName,
            id: widget.categoryId,
            isParent: isParent,
            description: finalDescription,
          );

      void refreshExpenseCategories() {
        Provider.of<ChangeExpenseItemEdit>(
          widget.contextExEdit!,
          listen: false,
        ).getAllExpenseItems();
        Provider.of<ChangeExpenseItem>(
          widget.contextEx!,
          listen: false,
        ).getAllExpenseItems();
      }

      void refreshIncomeCategories() {
        Provider.of<ChangeIncomeItemEdit>(
          widget.contextInEdit!,
          listen: false,
        ).getIncomeItems();
        if (widget.contextIn != null) {
          Provider.of<ChangeIncomeItem>(
            widget.contextIn!,
            listen: false,
          ).getIncomeItems();
        }
      }

      if (widget.contextInEdit != null) {
        final incomeItems = sharedPrefs.getItems('income items');
        if (widget.categoryName != null) {
          incomeItems.removeWhere(
            (item) =>
                (widget.categoryId != null && item.id == widget.categoryId) ||
                item.text == widget.categoryName,
          );
        }
        incomeItems.removeWhere(
          (item) =>
              item.text == effectiveCategoryName &&
              item.id != widget.categoryId,
        );
        incomeItems.add(
          buildCategory(
            finalCategoryIcon ?? widget.categoryIcon ?? Icons.category_outlined,
          ),
        );
        sharedPrefs.saveItems('income items', incomeItems);
        refreshIncomeCategories();
      } else {
        final finalParent = context.read<ChangeCategory>().parentItem;
        final selectedIcon =
            finalCategoryIcon ?? widget.categoryIcon ?? Icons.category_outlined;

        if (widget.categoryName == null && widget.parentItem == null) {
          if (finalParent!.text == getTranslated(context, 'Parent category')!) {
            sharedPrefs.saveItems(finalCategoryName, [
              buildCategory(selectedIcon, isParent: true),
            ]);

            final names = sharedPrefs.parentExpenseItemNames;
            if (!names.contains(finalCategoryName)) {
              names.add(finalCategoryName);
            }
            sharedPrefs.parentExpenseItemNames = names;
          } else {
            final items = sharedPrefs.getItems(finalParent.text)
              ..add(buildCategory(selectedIcon));
            sharedPrefs.saveItems(finalParent.text, items);
          }
          refreshExpenseCategories();
        } else if (widget.parentItem == null) {
          final hasChanged =
              categoryNameChanged ||
              widget.categoryIcon != finalCategoryIcon ||
              widget.description != finalDescription;
          if (hasChanged) {
            final oldName = widget.categoryName!;
            final items = sharedPrefs.getItems(oldName);
            if (items.isNotEmpty) {
              items.removeAt(0);
            }
            items.insert(0, buildCategory(selectedIcon, isParent: true));

            if (effectiveCategoryName != oldName) {
              sharedPrefs.removeItem(oldName);
              sharedPrefs.saveItems(effectiveCategoryName, items);
              final names = sharedPrefs.parentExpenseItemNames;
              names.remove(oldName);
              if (!names.contains(effectiveCategoryName)) {
                names.insert(0, effectiveCategoryName);
              }
              sharedPrefs.parentExpenseItemNames = names;
            } else {
              sharedPrefs.saveItems(effectiveCategoryName, items);
            }
            refreshExpenseCategories();
          }
        } else {
          final hasChanged =
              finalParent!.text != widget.parentItem!.text ||
              widget.categoryIcon != finalCategoryIcon ||
              categoryNameChanged ||
              widget.description != finalDescription;
          if (hasChanged) {
            final oldParentName = widget.parentItem!.text;
            final oldItems = sharedPrefs.getItems(oldParentName)
              ..removeWhere(
                (item) =>
                    (widget.categoryId != null &&
                        item.id == widget.categoryId) ||
                    item.text == widget.categoryName,
              );
            final newItem = buildCategory(selectedIcon);

            if (finalParent.text != oldParentName) {
              final destination = sharedPrefs.getItems(finalParent.text)
                ..add(newItem);
              sharedPrefs.saveItems(finalParent.text, destination);
              sharedPrefs.saveItems(oldParentName, oldItems);
            } else {
              oldItems.add(newItem);
              sharedPrefs.saveItems(oldParentName, oldItems);
            }
            refreshExpenseCategories();
          }
        }
      }
      Navigator.pop(context);
    }

    if (widget.categoryName == null && widget.parentItem == null) {
      return SaveButton(false, saveCategoryFunction, null);
    } else {
      return SaveAndDeleteButton(
        saveAndDeleteInput: false,
        saveCategory: saveCategoryFunction,
        categoryName: widget.categoryName,
        categoryId: widget.categoryId,
        parentExpenseItem: widget.parentItem?.text,
        contextEx: widget.contextEx,
        contextExEdit: widget.contextExEdit,
        contextIn: widget.contextIn,
        contextInEdit: widget.contextInEdit,
      );
    }
  }
}
