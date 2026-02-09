import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/pokemon.dart';

/// Card แสดง Pokémon พร้อมแอนิเมชันสุดอลังการ
/// ใช้ AnimationController หลายตัวสำหรับเอฟเฟกต์ที่สวยงามและมีชีวิตชีวา
class PokemonCard extends StatefulWidget {
  final Pokemon pokemon;
  final Animation<double> animation;
  final VoidCallback onTap;

  const PokemonCard({
    super.key,
    required this.pokemon,
    required this.animation,
    required this.onTap,
  });

  @override
  State<PokemonCard> createState() => _PokemonCardState();
}

class _PokemonCardState extends State<PokemonCard>
    with TickerProviderStateMixin {
  late AnimationController _floatingController;
  late AnimationController _scaleController;
  late AnimationController _shimmerController;
  late AnimationController _rotationController;
  
  late Animation<double> _floatingAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _shimmerAnimation;
  late Animation<double> _rotationAnimation;

  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    
    // Floating Animation - ลอยขึ้นลงแบบนุ่มนวล
    _floatingController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    
    _floatingAnimation = Tween<double>(
      begin: -5.0,
      end: 5.0,
    ).animate(CurvedAnimation(
      parent: _floatingController,
      curve: Curves.easeInOut,
    ));

    // Scale Animation - ขยายเมื่อ hover
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeOutBack,
    ));

    // Shimmer Animation - แสงวิ่งผ่าน
    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    )..repeat();
    
    _shimmerAnimation = Tween<double>(
      begin: -1.0,
      end: 2.0,
    ).animate(CurvedAnimation(
      parent: _shimmerController,
      curve: Curves.easeInOut,
    ));

    // Rotation Animation - หมุนเล็กน้อย
    _rotationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 0.02,
    ).animate(CurvedAnimation(
      parent: _rotationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _floatingController.dispose();
    _scaleController.dispose();
    _shimmerController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  void _onHoverChange(bool isHovered) {
    setState(() => _isHovered = isHovered);
    if (isHovered) {
      _scaleController.forward();
      _rotationController.forward();
    } else {
      _scaleController.reverse();
      _rotationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - widget.animation.value)),
          child: Opacity(
            opacity: widget.animation.value,
            child: child,
          ),
        );
      },
      child: _buildAnimatedCard(context),
    );
  }

  Widget _buildAnimatedCard(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _floatingAnimation,
        _scaleAnimation,
        _shimmerAnimation,
        _rotationAnimation,
      ]),
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatingAnimation.value),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Transform.rotate(
              angle: _rotationAnimation.value,
              child: MouseRegion(
                onEnter: (_) => _onHoverChange(true),
                onExit: (_) => _onHoverChange(false),
                child: _buildCard(context),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(BuildContext context) {
    final primaryColor = Pokemon.typeColor(widget.pokemon.types.first);

    return GestureDetector(
      onTap: () {
        // เพิ่ม bounce animation เมื่อแตะ
        _scaleController.forward().then((_) => _scaleController.reverse());
        widget.onTap();
      },
      child: Container(
        decoration: BoxDecoration(
          color: primaryColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isHovered 
                ? primaryColor.withOpacity(0.6) 
                : primaryColor.withOpacity(0.3),
            width: _isHovered ? 2 : 1,
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 2,
                    offset: const Offset(0, 8),
                  ),
                ]
              : [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              // Shimmer effect overlay
              Positioned.fill(
                child: _buildShimmerEffect(primaryColor),
              ),
              // Background Pokéball watermark
              Positioned(
                bottom: -15,
                right: -15,
                child: AnimatedBuilder(
                  animation: _floatingController,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: _floatingController.value * 0.1,
                      child: Icon(
                        Icons.catching_pokemon,
                        size: 80,
                        color: primaryColor.withOpacity(0.08),
                      ),
                    );
                  },
                ),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ID with pulse
                    AnimatedBuilder(
                      animation: _floatingController,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: 1.0 + (_floatingController.value * 0.05),
                          child: Text(
                            '#${widget.pokemon.id.toString().padLeft(3, '0')}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: primaryColor.withOpacity(0.6),
                            ),
                          ),
                        );
                      },
                    ),
                    // Name
                    Text(
                      widget.pokemon.name[0].toUpperCase() + 
                          widget.pokemon.name.substring(1),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // Type badges with stagger
                    Wrap(
                      spacing: 4,
                      children: widget.pokemon.types.asMap().entries.map((entry) {
                        final index = entry.key;
                        final type = entry.value;
                        return TweenAnimationBuilder<double>(
                          duration: Duration(milliseconds: 300 + (index * 100)),
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Pokemon.typeColor(type),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: _isHovered
                                      ? [
                                          BoxShadow(
                                            color: Pokemon.typeColor(type)
                                                .withOpacity(0.5),
                                            blurRadius: 8,
                                            spreadRadius: 1,
                                          ),
                                        ]
                                      : [],
                                ),
                                child: Text(
                                  type,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }).toList(),
                    ),
                    const Spacer(),
                    // Hero image with bounce
                    Center(
                      child: AnimatedBuilder(
                        animation: _floatingController,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: Offset(
                              0, 
                              math.sin(_floatingController.value * 2 * math.pi) * 3,
                            ),
                            child: Transform.scale(
                              scale: _isHovered ? 1.1 : 1.0,
                              child: Hero(
                                tag: 'pokemon-${widget.pokemon.id}',
                                child: CachedNetworkImage(
                                  imageUrl: widget.pokemon.imageUrl,
                                  height: 90,
                                  width: 90,
                                  fit: BoxFit.contain,
                                  placeholder: (context, url) => const SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.catching_pokemon, size: 60),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerEffect(Color primaryColor) {
    return AnimatedBuilder(
      animation: _shimmerAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shimmerAnimation.value * 200, 0),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.transparent,
                  primaryColor.withOpacity(0.1),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        );
      },
    );
  }
}
