import 'dart:ui';

import 'package:flutter/material.dart';

void main() {
  runApp(const MaterialApp(home: MyCanvas()));
}

class MyCanvas extends StatefulWidget {
  const MyCanvas({super.key});

  @override
  State<MyCanvas> createState() => _MyCanvasState();
}

class _MyCanvasState extends State<MyCanvas> {
  List<Offset> candidates = [
    const Offset(100, 155),
    const Offset(195, 225),
    const Offset(265, 300),
  ];
  List<Offset> draggablePoints = [
    const Offset(200, 225),
    const Offset(255, 275),
    const Offset(300, 335),
    const Offset(367, 398),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            final pos = details.localPosition;

            for (int i = 0; i < draggablePoints.length; i++) {
              if ((pos - draggablePoints[i]).distance < 30) {
                draggablePoints[i] = pos;
                return;
              }
            }
          });
        },
        child: CustomPaint(
          size: Size.infinite,
          painter: MyPainter(
            candidates: candidates,
            draggablePoints: draggablePoints,
          ),
          child: Container(),
        ),
      ),
    );
  }
}

class MyPainter extends CustomPainter {
  List<Offset> candidates;
  List<Offset> draggablePoints;
  MyPainter({required this.candidates, required this.draggablePoints});
  static const double radius = 25;

  @override
  void paint(Canvas canvas, Size size) {
    Offset line = calculateBestFitLine(candidates, canvas, size);

    // reduced point
    Offset startPoint = setStartPoint(canvas, candidates, line);

    // all 5 points
    List<Offset> allPoints = [startPoint, ...draggablePoints];

    // find path
    Path finalPath = drawPath(allPoints, canvas);

    //fill circles
    drawCircles(canvas, finalPath);

    // debug overlay
    showDebug(canvas, candidates, startPoint, allPoints);
  }

  // find the line(Simple Linear Regression)
  Offset calculateBestFitLine(List<Offset> c, Canvas canvas, Size size) {
    int n = c.length;
    double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;

    for (var p in c) {
      sumX += p.dx;
      sumY += p.dy;
      sumXY += p.dx * p.dy;
      sumX2 += p.dx * p.dx;
    }

    double denominator = n * sumX2 - sumX * sumX;
    // for slope
    double m = denominator == 0 ? 0 : (n * sumXY - sumX * sumY) / denominator;
    // for intercept
    double b = denominator != 0
        ? (sumY * sumX2 - sumX * sumXY) / denominator
        : 0;

    //coordinates of best fit line
    final Offset lineStart = Offset(0, m * 0 + b),
        lineEnd = Offset(size.width, m * size.width + b);

    //draw best fit line
    canvas.drawLine(
      lineStart,
      lineEnd,
      Paint()
        ..color = Colors.grey.withOpacity(0.5)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );

    return Offset(m, b);
  }

  // projecting candidates to line
  Offset projectToLine(Offset point, Offset line) {
    double m = line.dx;
    double b = line.dy;
    double x0 = point.dx, y0 = point.dy;

    double xProj = (x0 + m * (y0 - b)) / (m * m + 1);
    double yProj = (m * xProj) + b;

    return Offset(xProj, yProj);
  }

  Offset setStartPoint(Canvas canvas, List<Offset> candidates, Offset line) {
    Offset? startPoint;
    Offset p2 = draggablePoints[0];
    double maxDist = 0;
    for (var point in candidates) {
      Offset projectedPoint = projectToLine(point, line);
      double dist = (projectedPoint - p2).distance;

      // projection visualization
      canvas..drawLine(
        point,
        projectedPoint,
        Paint()
          ..color = Colors.grey
          ..strokeWidth = 1,
      );

      if (dist > maxDist) {
        maxDist = dist;
        startPoint = projectedPoint;
      }
    }
    return startPoint!;
  }

  Offset catMullRom(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
    double t2 = t * t;
    double t3 = t2 * t;

    double x =
        0.5 *
        ((2 * p1.dx) +
            (-p0.dx + p2.dx) * t +
            (2 * p0.dx - 5 * p1.dx + 4 * p2.dx - p3.dx) * t2 +
            (-p0.dx + 3 * p1.dx - 3 * p2.dx + p3.dx) * t3);

    double y =
        0.5 *
        ((2 * p1.dy) +
            (-p0.dy + p2.dy) * t +
            (2 * p0.dy - 5 * p1.dy + 4 * p2.dy - p3.dy) * t2 +
            (-p0.dy + 3 * p1.dy - 3 * p2.dy + p3.dy) * t3);

    return Offset(x, y);
  }

  Path drawPath(List<Offset> points, Canvas canvas) {
    Path path = Path();
    path.moveTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      Offset p0 = i == 0 ? points[0] : points[i - 1];
      Offset p1 = points[i];
      Offset p2 = points[i + 1];
      Offset p3 = i + 2 < points.length ? points[i + 2] : points.last;

      for (double t = 0; t <= 1; t += 0.05) {
        Offset point = catMullRom(p0, p1, p2, p3, t);
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.grey
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    return path;
  }

  void drawCircles(Canvas canvas, Path path) {
    PathMetric metric = path.computeMetrics().first;
    Size? size;

    double diameter = radius * 2;
    double currentDistance = radius;

    Paint paint = Paint()
      ..color = Colors.blue.withOpacity(.5)
      ..strokeWidth = 2;

    while (currentDistance - radius < metric.length) {
      Tangent? tangent = metric.getTangentForOffset(currentDistance);
      if (tangent != null) {
        if (currentDistance + radius > metric.length) {
          canvas.save();

          canvas.clipPath(
            path.shift(
              Offset.fromDirection(tangent.position.direction, radius),
            ),
          );

          canvas.drawCircle(tangent.position, radius, paint);
          canvas.restore();
        } else {
          canvas.drawCircle(tangent.position, radius, paint);
        }
      }
      currentDistance += diameter - .5;
    }
  }

  void showDebug(
    Canvas canvas,
    List<Offset> candidates,
    Offset startPoint,
    List<Offset> allPoints,
  ) {
    // candidates visualization
    for (var point in candidates) {
      canvas.drawCircle(point, 5, Paint()..color = Colors.red);
    }
    for (var p in allPoints)
      canvas.drawCircle(p, 15, Paint()..color = Colors.green);

    // start point visualization
    canvas.drawCircle(
      startPoint,
      15,
      Paint()
        ..color = Colors.orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant MyPainter oldDelegate) {
    return true;
  }
}
