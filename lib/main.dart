import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() => runApp(const FootballApp());

class FootballApp extends StatelessWidget {
  const FootballApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'مهند فوتبول',
    theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto', colorSchemeSeed: const Color(0xff16a34a)),
    home: const GamePage(),
  );
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});
  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final Stopwatch clock = Stopwatch();
  Timer? loop;
  Offset move = Offset.zero;
  Offset player = const Offset(.5, .77);
  Offset ball = const Offset(.5, .70);
  Offset ballVelocity = Offset.zero;
  double keeperX = .5;
  int score = 0, attempts = 0;
  bool shooting = false, goalFlash = false;
  String message = 'حرّك اللاعب وسدّد نحو المرمى';
  DateTime last = DateTime.now();

  @override
  void initState() {
    super.initState();
    last = DateTime.now();
    loop = Timer.periodic(const Duration(milliseconds: 16), (_) => tick());
  }

  @override
  void dispose() { loop?.cancel(); super.dispose(); }

  void tick() {
    if (!mounted) return;
    final now = DateTime.now();
    final dt = (now.difference(last).inMilliseconds / 1000).clamp(0.0, .04);
    last = now;
    setState(() {
      if (ballVelocity.distance > .005) {
        ball += ballVelocity * dt;
        ballVelocity *= math.pow(.985, dt * 60).toDouble();
      }
      final target = ball.dx.clamp(.18, .82);
      keeperX += (target - keeperX) * (dt * 1.7).clamp(0.0, 1.0);
      if (ball.dy < .105 && ballVelocity.dy < 0) {
        if ((ball.dx - keeperX).abs() < .105) {
          ballVelocity = Offset(ballVelocity.dx * -0.65, .40);
          message = 'تصدى الحارس! حاول مرة ثانية';
        } else if (ball.dx > .29 && ball.dx < .71) {
          score++;
          goalFlash = true;
          message = 'جوووول! أحسنت يا بطل';
          ballVelocity = Offset.zero;
          Future.delayed(const Duration(milliseconds: 900), () {
            if (mounted) setState(() { goalFlash = false; resetPositions(); });
          });
        }
      }
      if (ball.dy > 1.04 || ball.dx < -.08 || ball.dx > 1.08) {
        ballVelocity = Offset.zero;
        message = 'خارج المرمى! سدّد من جديد';
        resetPositions();
      }
      if (!shooting && ballVelocity.distance < .005) {
        player = Offset(
          (player.dx + move.dx * dt * .42).clamp(.08, .92),
          (player.dy + move.dy * dt * .42).clamp(.48, .90),
        );
        ball = Offset(player.dx, (player.dy - .065).clamp(.1, .96));
      }
    });
  }

  void resetPositions() {
    player = const Offset(.5, .77);
    ball = const Offset(.5, .70);
    ballVelocity = Offset.zero;
    shooting = false;
  }

  void shoot() {
    if (ballVelocity.distance > .02) return;
    attempts++;
    shooting = true;
    final aim = Offset((.5 - keeperX) * .18 + (player.dx - .5) * -.12, -1);
    ballVelocity = Offset(aim.dx, -1.15);
    message = 'تسديدة قوية!';
  }

  void restart() {
    setState(() { score = 0; attempts = 0; message = 'بدأت مباراة جديدة!'; resetPositions(); });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff071b16),
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
          child: Row(children: [
            const Icon(Icons.sports_soccer, color: Colors.white, size: 30),
            const SizedBox(width: 9),
            const Expanded(child: Text('مهند فوتبول', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
            scoreBox('الأهداف', '$score'),
            const SizedBox(width: 8),
            scoreBox('التسديدات', '$attempts'),
            IconButton(onPressed: restart, icon: const Icon(Icons.refresh, color: Colors.white)),
          ]),
        ),
        Expanded(child: LayoutBuilder(builder: (context, c) => Center(
          child: AspectRatio(
            aspectRatio: c.maxWidth / c.maxHeight > .72 ? .72 : c.maxWidth / c.maxHeight,
            child: Stack(children: [
              Positioned.fill(child: CustomPaint(painter: FieldPainter(player: player, ball: ball, keeperX: keeperX, goal: goalFlash))),
              Positioned(left: 0, right: 0, bottom: 8, child: Text(message, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600, shadows: [Shadow(blurRadius: 5, color: Colors.black)]))),
            ]),
          ),
        ))),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            GestureDetector(
              onPanUpdate: (d) => setState(() => move = Offset((d.localPosition.dx - 48) / 48, (d.localPosition.dy - 48) / 48).distance > 1
                ? (Offset((d.localPosition.dx - 48) / 48, (d.localPosition.dy - 48) / 48) / Offset((d.localPosition.dx - 48) / 48, (d.localPosition.dy - 48) / 48).distance)
                : Offset((d.localPosition.dx - 48) / 48, (d.localPosition.dy - 48) / 48)),
              onPanEnd: (_) => setState(() => move = Offset.zero),
              child: Container(width: 112, height: 112, decoration: BoxDecoration(color: Colors.white.withOpacity(.12), shape: BoxShape.circle, border: Border.all(color: Colors.white38, width: 2)),
                child: Center(child: Container(width: 48, height: 48, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.control_camera, color: Color(0xff166534), size: 30)))),
            ),
            GestureDetector(onTap: shoot, child: Container(width: 104, height: 104,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xfff59e0b), border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4))]),
              child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.sports_soccer, size: 36, color: Colors.white),
                Text('تسديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ]))),
          ]),
        ),
      ])),
    );
  }

  Widget scoreBox(String title, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(12)),
    child: Column(children: [Text(title, style: const TextStyle(color: Colors.white70, fontSize: 10)), Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))]),
  );
}

class FieldPainter extends CustomPainter {
  final Offset player, ball;
  final double keeperX;
  final bool goal;
  FieldPainter({required this.player, required this.ball, required this.keeperX, required this.goal});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xff15803d), Color(0xff166534)]).createShader(rect));
    final stripe = Paint()..color = Colors.white.withOpacity(.045);
    for (int i = 0; i < 8; i++) { if (i.isEven) canvas.drawRect(Rect.fromLTWH(0, h*i/8, w, h/8), stripe); }
    final line = Paint()..color = Colors.white.withOpacity(.75)..style = PaintingStyle.stroke..strokeWidth = 2;
    canvas.drawRect(Rect.fromLTWH(w*.055, h*.025, w*.89, h*.95), line);
    canvas.drawLine(Offset(w*.055, h*.5), Offset(w*.945, h*.5), line);
    canvas.drawCircle(Offset(w*.5, h*.5), w*.13, line);
    canvas.drawRect(Rect.fromLTWH(w*.22, h*.025, w*.56, h*.19), line);
    canvas.drawRect(Rect.fromLTWH(w*.36, h*.025, w*.28, h*.09), line);
    final goalPaint = Paint()..color = goal ? const Color(0xffffd54f) : Colors.white..style = PaintingStyle.stroke..strokeWidth = 5;
    canvas.drawRect(Rect.fromLTWH(w*.30, h*.018, w*.40, h*.075), goalPaint);
    // Net
    final net = Paint()..color = Colors.white.withOpacity(.22)..strokeWidth = 1;
    for (int i=1;i<8;i++) canvas.drawLine(Offset(w*(.30+i*.05), h*.02), Offset(w*(.30+i*.05), h*.09), net);
    for (int i=1;i<3;i++) canvas.drawLine(Offset(w*.30, h*(.02+i*.023)), Offset(w*.70, h*(.02+i*.023)), net);
    drawPerson(canvas, Offset(w*keeperX, h*.12), const Color(0xffdc2626), 16);
    drawPerson(canvas, Offset(w*player.dx, h*player.dy), const Color(0xff2563eb), 18);
    final b = Offset(w*ball.dx, h*ball.dy);
    canvas.drawCircle(b.translate(2, 4), 10, Paint()..color = Colors.black38);
    canvas.drawCircle(b, 9, Paint()..color = Colors.white);
    canvas.drawCircle(b, 9, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawCircle(b, 3, Paint()..color = Colors.black);
  }

  void drawPerson(Canvas canvas, Offset p, Color color, double radius) {
    canvas.drawCircle(p.translate(1, 4), radius+2, Paint()..color = Colors.black26);
    canvas.drawCircle(p, radius, Paint()..color = color);
    canvas.drawCircle(p.translate(0, -radius*.25), radius*.35, Paint()..color = const Color(0xffffd7b5));
    canvas.drawLine(p.translate(-radius*.5, radius*.55), p.translate(-radius*.8, radius*1.2), Paint()..color = Colors.white..strokeWidth = 4..strokeCap = StrokeCap.round);
    canvas.drawLine(p.translate(radius*.5, radius*.55), p.translate(radius*.8, radius*1.2), Paint()..color = Colors.white..strokeWidth = 4..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant FieldPainter old) => old.player != player || old.ball != ball || old.keeperX != keeperX || old.goal != goal;
}
