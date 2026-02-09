import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/pokemon.dart';

/// Widget สำหรับแต่ละ item ใน ListView พร้อมแอนิเมชันสุดอลังการ
class AnimatedListItem extends StatefulWidget {
  final Pokemon pokemon;
  final Animation<double> animation;
  final VoidCallback onTap;

  const AnimatedListItem({
    super.key,
    required this.pokemon,
    required this.animation,
    required this.onTap,
  });

  @override
  State<AnimatedListItem> createState() => _AnimatedListItemState();
}

class _AnimatedListItemState extends State<AnimatedListItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    
    // Pulse animation สำหรับ background
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Pokemon.typeColor(widget.pokemon.types.first);

    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(-50 * (1 - widget.animation.value), 0),
          child: Opacity(
            opacity: widget.animation.value,
            child: Transform.scale(
              scale: 0.9 + (widget.animation.value * 0.1),
              child: child,
            ),
          ),
        );
      },
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return MouseRegion(
            onEnter: (_) => setState(() => _isHovered = true),
            onExit: (_) => setState(() => _isHovered = false),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              margin: EdgeInsets.only(
                bottom: 12,
                left: _isHovered ? 8 : 0,
                right: _isHovered ? 8 : 0,
              ),
              transform: Matrix4.identity()
                ..translate(0.0, _isHovered ? -4.0 : 0.0),
              child: Card(
                elevation: _isHovered ? 12 : 2,
                shadowColor: primaryColor.withOpacity(0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _isHovered
                        ? primaryColor.withOpacity(0.5)
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        primaryColor.withOpacity(0.05 + (_pulseAnimation.value * 0.05)),
                        primaryColor.withOpacity(0.02),
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Pokéball watermark ที่หมุน
                      Positioned(
                        right: -20,
                        top: -20,
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            return Transform.rotate(
                              angle: _pulseController.value * 2 * math.pi,
                              child: Icon(
                                Icons.catching_pokemon,
                                size: 100,
                                color: primaryColor.withOpacity(0.05),
                              ),
                            );
                          },
                        ),
                      ),
                      // เนื้อหา ListTile
                      ListTile(
                        onTap: widget.onTap,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        // รูป Pokemon พร้อม Hero transition และ scale animation
                        leading: AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _isHovered
                                  ? 1.2
                                  : 1.0 + (math.sin(_pulseAnimation.value * math.pi) * 0.05),
                              child: Transform.rotate(
                                angle: _isHovered ? 0.1 : 0,
                                child: Hero(
                                  tag: 'pokemon-${widget.pokemon.id}',
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: primaryColor.withOpacity(0.3),
                                        width: 2,
                                      ),
                                    ),
                                    child: CachedNetworkImage(
                                      imageUrl: widget.pokemon.imageUrl,
                                      width: 60,
                                      height: 60,
                                      placeholder: (_, __) => const SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      ),
                                      errorWidget: (_, __, ___) =>
                                          const Icon(Icons.catching_pokemon, size: 50),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        // ชื่อและหมายเลข
                        title: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: _isHovered ? 17 : 16,
                            color: Colors.black87,
                          ),
                          child: Text(
                            widget.pokemon.name[0].toUpperCase() +
                                widget.pokemon.name.substring(1),
                          ),
                        ),
                        subtitle: AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: 1.0 + (_pulseAnimation.value * 0.02),
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '#${widget.pokemon.id.toString().padLeft(3, '0')}',
                                style: TextStyle(
                                  color: primaryColor.withOpacity(0.7),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                        // Type badges พร้อม staggered animation
                        trailing: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: widget.pokemon.types.asMap().entries.map((entry) {
                            final index = entry.key;
                            final type = entry.value;
                            return TweenAnimationBuilder<double>(
                              duration: Duration(milliseconds: 400 + (index * 150)),
                              tween: Tween(begin: 0.0, end: 1.0),
                              curve: Curves.elasticOut,
                              builder: (context, value, child) {
                                return Transform.scale(
                                  scale: value,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: _isHovered ? 12 : 10,
                                      vertical: _isHovered ? 6 : 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Pokemon.typeColor(type),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: _isHovered
                                          ? [
                                              BoxShadow(
                                                color: Pokemon.typeColor(type)
                                                    .withOpacity(0.6),
                                                blurRadius: 8,
                                                spreadRadius: 2,
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Text(
                                      type,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: _isHovered ? 12 : 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
