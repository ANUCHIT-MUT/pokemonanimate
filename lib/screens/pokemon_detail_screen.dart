import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/pokemon.dart';
import '../widgets/pokemon_stats.dart';

// Animation state enum
enum AnimationState {
  playing,
  paused,
  stopped,
}

/// หน้ารายละเอียด Pokémon
/// Animation ที่ใช้:
/// - Hero (รูปภาพ Pokémon)
/// - SlideTransition + FadeTransition (bottom sheet เลื่อนขึ้น)
/// - Rotating Pokéball background decoration
/// - Staggered stat bars (ใน PokemonStats widget)
class PokemonDetailScreen extends StatefulWidget {
  final Pokemon pokemon;

  const PokemonDetailScreen({super.key, required this.pokemon});

  @override
  State<PokemonDetailScreen> createState() => _PokemonDetailScreenState();
}

class _PokemonDetailScreenState extends State<PokemonDetailScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  
  // Infinite loop animations สำหรับ Pokemon
  late AnimationController _floatController;
  late AnimationController _rotateController;
  late AnimationController _pulseController;
  late AnimationController _glowController;
  late AnimationController _rotation3DController; // 3D Y-axis rotation
  
  late Animation<double> _floatAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _rotation3DAnimation; // 3D Y-axis rotation
  
  // Physics-based spring animation สำหรับการดึงและปล่อย
  late AnimationController _springController;
  Offset _dragOffset = Offset.zero;
  Offset _springOffset = Offset.zero;
  
  // Animation control state
  AnimationState _animationState = AnimationState.playing;

  @override
  void initState() {
    super.initState();
    
    // Fade controller สำหรับ entrance animation
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Fade in delayed (เพื่อให้ Hero animation เล่นจบก่อน)
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fadeController,
        curve: const Interval(0.3, 1.0),
      ),
    );

    // Slide up bottom sheet
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _fadeController,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOut),
      ),
    );

    // ===== INFINITE LOOP ANIMATIONS =====
    
    // Float animation - ลอยขึ้นลงอย่างนุ่มนวล
    _floatController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    )..repeat(reverse: true);
    
    _floatAnimation = Tween<double>(
      begin: -15.0,
      end: 15.0,
    ).animate(CurvedAnimation(
      parent: _floatController,
      curve: Curves.easeInOut,
    ));
    
    // Rotate animation - หมุนซ้าย-ขวาแบบนุ่มนวล
    _rotateController = AnimationController(
      duration: const Duration(milliseconds: 4000),
      vsync: this,
    )..repeat(reverse: true);
    
    _rotateAnimation = Tween<double>(
      begin: -0.1,
      end: 0.1,
    ).animate(CurvedAnimation(
      parent: _rotateController,
      curve: Curves.easeInOut,
    ));
    
    // Pulse animation - ขยายหดเล็กน้อย
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    // Glow animation - แสงเรืองรอบๆ
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    )..repeat(reverse: true);
    
    _glowAnimation = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));
    
    // 3D Y-axis rotation - หมุนรอบแกน Y แบบ 3D
    _rotation3DController = AnimationController(
      duration: const Duration(milliseconds: 5000),
      vsync: this,
    )..repeat(); // หมุนวนไปเรื่อยๆ
    
    _rotation3DAnimation = Tween<double>(
      begin: 0.0,
      end: 6.28319, // 2π radians = 360°
    ).animate(CurvedAnimation(
      parent: _rotation3DController,
      curve: Curves.linear,
    ));
    
    // ===== SPRING PHYSICS ANIMATION =====
    
    // Spring controller สำหรับ physics-based animation
    _springController = AnimationController.unbounded(
      vsync: this,
    )..addListener(() {
      setState(() {
        _springOffset = Offset(
          _springController.value,
          _springController.value * 0.5, // เพิ่มการเคลื่อนไหว Y axis
        );
      });
    });

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _floatController.dispose();
    _rotateController.dispose();
    _pulseController.dispose();
    _glowController.dispose();
    _rotation3DController.dispose();
    _springController.dispose();
    super.dispose();
  }

  // ===== SPRING PHYSICS METHODS =====
  
  /// เมื่อเริ่มดึง Pokemon
  void _onPanStart(DragStartDetails details) {
    _springController.stop();
  }
  
  /// ขณะดึง Pokemon - ติดตาม offset (ไม่เปลี่ยน controller)
  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffset += details.delta;
      // ใช้ dragOffset โดยตรง ไม่ผ่าน controller ขณะดึง
      _springOffset = _dragOffset;
    });
  }
  
  /// เมื่อปล่อย Pokemon - ใช้ spring physics เด้งกลับ
  void _onPanEnd(DragEndDetails details) {
    // คำนวณ velocity จากการปล่อย
    final velocity = details.velocity.pixelsPerSecond;
    
    // ใช้ระยะที่ดึงจริงๆ (X axis) เป็นจุดเริ่มต้น
    final dragDistance = _dragOffset.dx;
    
    // สร้าง SpringDescription (ลด damping มากๆ เพื่อให้เด้งชัดเจน!)
    const spring = SpringDescription(
      mass: 1.0,
      stiffness: 1000.0,  // เพิ่มความแข็งให้สปริงตอบสนองเร็ว
      damping: 1.5,       // ลดลงมากๆ เพื่อให้เด้งหลายครั้ง!
    );
    
    // สร้าง SpringSimulation - ใช้ระยะที่ดึงเป็นจุดเริ่มต้น!
    final simulation = SpringSimulation(
      spring,
      dragDistance,     // เริ่มจากตำแหน่งที่ดึงจริงๆ
      0.0,              // กลับไปที่ศูนย์
      velocity.dx / 50, // velocity จากการปล่อย
      tolerance: const Tolerance(
        distance: 0.01,
        velocity: 0.01,
      ),
    );
    
    // Reset controller แล้ว animate ด้วย spring
    _springController.value = dragDistance;
    _springController.animateWith(simulation);
    
    // รีเซ็ต drag offset
    _dragOffset = Offset.zero;
  }
  
  // ===== ANIMATION CONTROL METHODS =====
  
  /// Play/Resume animations
  void _playAnimations() {
    setState(() {
      _animationState = AnimationState.playing;
    });
    _floatController.repeat(reverse: true);
    _rotateController.repeat(reverse: true);
    _pulseController.repeat(reverse: true);
    _glowController.repeat(reverse: true);
    _rotation3DController.repeat();
  }
  
  /// Pause animations at current position
  void _pauseAnimations() {
    setState(() {
      _animationState = AnimationState.paused;
    });
    _floatController.stop();
    _rotateController.stop();
    _pulseController.stop();
    _glowController.stop();
    _rotation3DController.stop();
  }
  
  /// Stop and reset animations to start
  void _stopAnimations() {
    setState(() {
      _animationState = AnimationState.stopped;
    });
    _floatController.reset();
    _rotateController.reset();
    _pulseController.reset();
    _glowController.reset();
    _rotation3DController.reset();
  }

  @override
  Widget build(BuildContext context) {
    final pokemon = widget.pokemon;
    final primaryColor = Pokemon.typeColor(pokemon.types.first);

    return Scaffold(
      backgroundColor: primaryColor,
      floatingActionButton: _buildControlButtons(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: Stack(
        children: [
          // Background Pokéball decoration (หมุนช้าๆ)
          Positioned(
            top: -50,
            right: -50,
            child: AnimatedBuilder(
              animation: _fadeController,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _fadeController.value * 0.5,
                  child: Opacity(
                    opacity: 0.1,
                    child: Icon(
                      Icons.catching_pokemon,
                      size: 250,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
          ),

          // Main content
          Column(
            children: [
              // Top section: back button + name + type + Hero image
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Custom app bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '#${pokemon.id.toString().padLeft(3, '0')}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      // Name
                      Text(
                        pokemon.name[0].toUpperCase() +
                            pokemon.name.substring(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Type badges
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children:
                            pokemon.types.map((type) {
                              return Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  type,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                      const SizedBox(height: 16),
                      // Hero image with EPIC infinite animations + DRAG PHYSICS + 3D ROTATION
                      GestureDetector(
                        onPanStart: _onPanStart,
                        onPanUpdate: _onPanUpdate,
                        onPanEnd: _onPanEnd,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([
                            _floatAnimation,
                            _rotateAnimation,
                            _pulseAnimation,
                            _glowAnimation,
                            _rotation3DAnimation, // เพิ่ม 3D rotation
                          ]),
                          builder: (context, child) {
                            return Transform.translate(
                              // รวม floating animation + spring offset
                              offset: Offset(
                                _springOffset.dx,
                                _floatAnimation.value + _springOffset.dy,
                              ),
                              child: Transform.rotate(
                                angle: _rotateAnimation.value,
                                child: Transform.scale(
                                  scale: _pulseAnimation.value,
                                  child: Transform(
                                    // 3D Transform รอบแกน Y
                                    transform: Matrix4.identity()
                                      ..setEntry(3, 2, 0.001) // Perspective
                                      ..rotateY(_rotation3DAnimation.value),
                                    alignment: Alignment.center,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.white.withOpacity(
                                              _glowAnimation.value * 0.6,
                                            ),
                                            blurRadius: 40 * _glowAnimation.value,
                                            spreadRadius: 10 * _glowAnimation.value,
                                          ),
                                        ],
                                      ),
                                      child: child,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                          child: Hero(
                            tag: 'pokemon-${pokemon.id}',
                            child: CachedNetworkImage(
                              imageUrl: pokemon.imageUrl,
                              height: 200,
                              width: 200,
                              fit: BoxFit.contain,
                              placeholder: (_, __) =>
                                  const CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                              errorWidget: (_, __, ___) => const Icon(
                                Icons.catching_pokemon,
                                size: 120,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom sheet with stats (slide up + fade in)
              Expanded(
                child: SlideTransition(
                  position: _slideAnimation,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Physical info (height/weight)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildInfoItem(
                                  'Weight',
                                  '${pokemon.weight} kg',
                                ),
                                Container(
                                  width: 1,
                                  height: 40,
                                  color: Colors.grey.shade300,
                                ),
                                _buildInfoItem(
                                  'Height',
                                  '${pokemon.height} m',
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            // Animated stat bars
                            PokemonStats(pokemon: pokemon),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Play button - แสดงเมื่อ paused หรือ stopped
        if (_animationState == AnimationState.paused || 
            _animationState == AnimationState.stopped)
          FloatingActionButton(
            heroTag: 'play',
            onPressed: _playAnimations,
            backgroundColor: Colors.green,
            child: const Icon(Icons.play_arrow, size: 30),
          ),
        
        // Pause button - แสดงเมื่อ playing
        if (_animationState == AnimationState.playing) ...[
          FloatingActionButton(
            heroTag: 'pause',
            onPressed: _pauseAnimations,
            backgroundColor: Colors.orange,
            child: const Icon(Icons.pause, size: 30),
          ),
          const SizedBox(height: 10),
        ],
        
        // Stop button - แสดงเมื่อ playing หรือ paused
        if (_animationState == AnimationState.playing || 
            _animationState == AnimationState.paused)
          FloatingActionButton(
            heroTag: 'stop',
            onPressed: _stopAnimations,
            backgroundColor: Colors.red,
            child: const Icon(Icons.stop, size: 30),
          ),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
