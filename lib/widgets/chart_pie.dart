import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import 'package:mizanaa/models/input_model.dart';

class ChartPie extends StatelessWidget {
  const ChartPie(this.transactionsSorted, {super.key});
  final List<InputModel> transactionsSorted;
  @override
  Widget build(BuildContext context) {
    bool haveRecords;
    String width;
    String height;
    double animationDuration;

    if ((transactionsSorted[0].category ?? '').trim().isEmpty) {
      haveRecords = false;
      width = '67%';
      height = '67%';
      animationDuration = 0;
    } else {
      haveRecords = true;
      width = '67%';
      height = '67%';
      animationDuration = 120;
    }

    return SfCircularChart(
      tooltipBehavior: TooltipBehavior(enable: haveRecords),
      annotations: <CircularChartAnnotation>[
        CircularChartAnnotation(
          width: width,
          height: height,
          widget: Annotations(haveRecords),
        ),
      ],
      series: <CircularSeries<InputModel, String>>[
        DoughnutSeries<InputModel, String>(
          startAngle: 90,
          endAngle: 90,
          animationDuration: animationDuration,
          // enableSmartLabels: haveRecords,
          sortingOrder: SortingOrder.descending,
          sortFieldValueMapper: (InputModel data, _) => data.category,
          enableTooltip: haveRecords,
          dataSource: transactionsSorted,
          pointColorMapper: (InputModel data, _) => data.color,
          xValueMapper: (InputModel data, _) =>
              localizedCategory(context, data.category),
          yValueMapper: (InputModel data, _) => data.amount,
          dataLabelSettings: DataLabelSettings(
            showZeroValue: true,
            useSeriesColor: true,
            labelPosition: ChartDataLabelPosition.outside,
            isVisible: haveRecords,
          ),
          innerRadius: '50%',
          radius: '67%',
        ),
      ],
    );
  }
}

class Annotations extends StatelessWidget {
  final bool haveRecords;
  const Annotations(this.haveRecords, {super.key});
  @override
  Widget build(BuildContext context) {
    return PhysicalModel(
      shape: BoxShape.circle,
      elevation: 10,
      shadowColor: Colors.black,
      color: const Color.fromRGBO(230, 230, 230, 1),
      child: Container(
        child: haveRecords == false
            ? Center(
                child: Text(
                  getTranslated(context, 'There is no data')!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color.fromRGBO(0, 0, 0, 0.5),
                    fontSize: AppTextSize.titleLarge,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
