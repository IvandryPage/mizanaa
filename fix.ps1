path = r"E:\mobile\prak final\expense-tracker2\lib\app_pages\add_category.dart"
s = [System.IO.File]::ReadAllText($path)
pattern = "sharedPrefs.getAllExpenseItemsLists().forEach("
idx = $s.IndexOf($pattern)
if ($idx -ge 0) {
  $lineStart = $s.LastIndexOf("`n", $idx) + 1
  $endMarker = "                    );"
  $end = $s.IndexOf($endMarker, $idx)
  if ($end -ge 0) {
    $endBlock = $end + $endMarker.Length
    $block = $s.Substring($lineStart, $endBlock - $lineStart)
    $newBlock = @"
                  for (var parentExpenseItem in sharedPrefs.getAllExpenseItemsLists()) {
                    for (var expenseItem in parentExpenseItem) {
                      allItemsWithIcons.add(
                        IconButton(
                          onPressed: () {
                            Navigator.of(context).pop(expenseItem.icon);
                          },
                          icon: Icon(expenseItem.icon, size: 40),
                        ),
                      );
                    }
                  }
"@
    $s2 = $s.Replace($block, $newBlock)
    [System.IO.File]::WriteAllText($path, $s2)
    Write-Output "done"
  } else { Write-Output "noend" }
} else { Write-Output "no" }
