import 'package:flutter/material.dart';

class SnobLogo extends StatelessWidget {
  const SnobLogo({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  static const Color snobDarkGreen =
      Color(0xFF215C45);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '홈으로 이동',
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 48),
          alignment: Alignment.centerLeft,
        ),
        child: const Text(
          'SNOB',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            color: snobDarkGreen,
          ),
        ),
      ),
    );
  }
}

class SnobWebHeader extends StatelessWidget {
  const SnobWebHeader({
    super.key,
    required this.onHome,
    this.actions = const [],
  });

  final VoidCallback onHome;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFE3EAE5),
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 1320,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal:
                  MediaQuery.of(context).size.width
                          >= 900
                      ? 32
                      : 16,
            ),
            child: Row(
              children: [
                SnobLogo(onTap: onHome),
                const Spacer(),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
