// lib/widgets/staggered_list.dart
import 'package:flutter/material.dart';
import 'fade_slide_transition.dart';

class StaggeredList extends StatelessWidget {
  final List<Widget> children;
  final Duration itemDuration;
  final Duration staggerDelay;
  final EdgeInsets? padding;
  final Axis direction;

  const StaggeredList({
    super.key,
    required this.children,
    this.itemDuration = const Duration(milliseconds: 400),
    this.staggerDelay = const Duration(milliseconds: 100),
    this.padding,
    this.direction = Axis.vertical,
  });

  @override
  Widget build(BuildContext context) {
    final items = children.asMap().entries.map((entry) {
      return FadeSlideTransition(
        duration: itemDuration,
        delay: staggerDelay * entry.key,
        offset: direction == Axis.vertical
            ? const Offset(0, 20)
            : const Offset(20, 0),
        child: entry.value,
      );
    }).toList();

    if (direction == Axis.vertical) {
      return ListView(
        padding: padding,
        children: items,
      );
    } else {
      return Row(
        children: items,
      );
    }
  }
}

class StaggeredColumn extends StatelessWidget {
  final List<Widget> children;
  final Duration itemDuration;
  final Duration staggerDelay;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;

  const StaggeredColumn({
    super.key,
    required this.children,
    this.itemDuration = const Duration(milliseconds: 400),
    this.staggerDelay = const Duration(milliseconds: 80),
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      children: children.asMap().entries.map((entry) {
        return FadeSlideTransition(
          duration: itemDuration,
          delay: staggerDelay * entry.key,
          child: entry.value,
        );
      }).toList(),
    );
  }
}