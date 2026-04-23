import 'package:flutter/material.dart';

import 'first_aid_screen.dart';

// ─── Brand Colors ────────────────────────────────────────────────────────────
class _AppColors {
  static const rose50 = Color(0xFFFFF0F3);
  static const rose100 = Color(0xFFFFD6DE);
  static const rose400 = Color(0xFFFF6B8A);
  static const rose500 = Color(0xFFFF4D6D);
  static const rose600 = Color(0xFFE8294F);
  static const rose700 = Color(0xFFC9184A);

  static const surface = Color(0xFFFFFBFC);
  static const cardBg = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF1A0A0E);
  static const textSecondary = Color(0xFF7A5562);
  static const divider = Color(0xFFFFE4EA);
}
// ─────────────────────────────────────────────────────────────────────────────

class FirstAidGuideScreen extends StatelessWidget {
  const FirstAidGuideScreen({super.key});

  final List<Map<String, dynamic>> firstAidCategories = const [
    {
      'title': 'CPR',
      'subtitle': 'Cardiopulmonary Resuscitation',
      'icon': Icons.favorite_rounded,
      'color': Color(0xFFFF4D6D),
      'bgColor': Color(0xFFFFECF0),
      'steps': [
        '1. Check the scene for safety',
        '2. Check responsiveness - tap and shout',
        '3. Call emergency services (999)',
        '4. Open airway - tilt head, lift chin',
        '5. Check breathing for 10 seconds',
        '6. If not breathing, start chest compressions',
        '7. Push hard and fast: 100-120 compressions/minute',
        '8. Depth: 2 inches (5cm) for adults',
        '9. Allow chest to recoil completely',
        '10. Continue until help arrives or person recovers',
      ],
      'warning':
          'If trained, give 2 rescue breaths after every 30 compressions',
    },
    {
      'title': 'Severe Bleeding',
      'subtitle': 'Hemorrhage Control',
      'icon': Icons.water_drop_rounded,
      'color': Color(0xFFE8294F),
      'bgColor': Color(0xFFFFE4EA),
      'steps': [
        '1. Apply direct pressure to the wound',
        '2. Use clean cloth, gauze, or hand',
        '3. Press firmly - do not remove soaked bandages',
        '4. Add more layers on top if needed',
        '5. Elevate the injured area above heart level',
        '6. Apply pressure to pressure points if needed',
        '7. Call emergency services immediately',
        '8. Keep person warm and lying down',
        '9. Monitor for shock symptoms',
        '10. Do not remove embedded objects',
      ],
      'warning': 'Call emergency services for severe bleeding immediately',
    },
    {
      'title': 'Burns',
      'subtitle': 'Thermal Injury Response',
      'icon': Icons.local_fire_department_rounded,
      'color': Color(0xFFFF7043),
      'bgColor': Color(0xFFFFF0EC),
      'steps': [
        '1. Remove person from heat source',
        '2. Cool the burn with cool (not cold) water',
        '3. Keep under running water for 10-20 minutes',
        '4. Remove jewelry and loose clothing',
        '5. Do not remove stuck clothing',
        '6. Cover with sterile, non-stick bandage',
        '7. Do not apply butter, oil, or ice',
        '8. Do not pop blisters',
        '9. For chemical burns: flush with water',
        '10. Seek medical help for large or deep burns',
      ],
      'warning':
          'For electrical or chemical burns, ensure power/source is off first',
    },
    {
      'title': 'Choking',
      'subtitle': 'Airway Obstruction',
      'icon': Icons.air_rounded,
      'color': Color(0xFFD81B60),
      'bgColor': Color(0xFFFCE4EC),
      'steps': [
        '1. Ask "Are you choking?" - if they can speak, encourage coughing',
        '2. If cannot speak/breathe, call for help',
        '3. Stand behind the person',
        '4. Wrap arms around their waist',
        '5. Make a fist with one hand',
        '6. Place fist just above the navel',
        '7. Grasp fist with other hand',
        '8. Give quick, upward thrusts',
        '9. Repeat until object is expelled or person becomes unconscious',
        '10. If unconscious, start CPR and call emergency',
      ],
      'warning': 'For infants, use back blows and chest thrusts instead',
    },
    {
      'title': 'Fractures',
      'subtitle': 'Broken Bone Management',
      'icon': Icons.healing_rounded,
      'color': Color(0xFF8E24AA),
      'bgColor': Color(0xFFF3E5F5),
      'steps': [
        '1. Do not move the person unless necessary',
        '2. Support the injured area above and below',
        '3. Immobilize the limb with splint if possible',
        '4. Use padded materials for splinting',
        '5. Apply ice wrapped in cloth (not directly on skin)',
        '6. Elevate if possible to reduce swelling',
        '7. Check circulation below injury',
        '8. Look for pale, blue, or cold fingers/toes',
        '9. Call emergency services for severe fractures',
        '10. Treat for shock if needed',
      ],
      'warning': 'Never try to straighten or realign a broken bone',
    },
    {
      'title': 'Poisoning',
      'subtitle': 'Toxic Substance Exposure',
      'icon': Icons.warning_rounded,
      'color': Color(0xFFF57F17),
      'bgColor': Color(0xFFFFF8E1),
      'steps': [
        '1. Call emergency services (999) immediately',
        '2. Check for scene safety',
        '3. Look for empty containers nearby',
        '4. Remove contaminated clothing',
        '5. Rinse skin with water for 15-20 minutes',
        '6. If swallowed: do not induce vomiting unless instructed',
        '7. If inhaled: move to fresh air',
        '8. Monitor breathing and consciousness',
        '9. Keep person calm and lying down',
        '10. Save container for medical professionals',
      ],
      'warning':
          'Do not give anything by mouth unless medical professional advises',
    },
    {
      'title': 'Heart Attack',
      'subtitle': 'Cardiac Emergency',
      'icon': Icons.monitor_heart_rounded,
      'color': Color(0xFFC62828),
      'bgColor': Color(0xFFFFEBEE),
      'steps': [
        '1. Call emergency services (999) immediately',
        '2. Have person sit or lie down comfortably',
        '3. Loosen tight clothing',
        '4. Give aspirin if available (325mg, chewed)',
        '5. Monitor breathing and consciousness',
        '6. Be prepared to perform CPR if needed',
        '7. Keep person calm and reassured',
        '8. Do not give food or drink',
        '9. Note time symptoms started',
        '10. Stay with person until help arrives',
      ],
      'warning': 'Symptoms: chest pain, shortness of breath, sweating, nausea',
    },
    {
      'title': 'Heat Stroke',
      'subtitle': 'Hyperthermia Emergency',
      'icon': Icons.wb_sunny_rounded,
      'color': Color(0xFFEF6C00),
      'bgColor': Color(0xFFFFF3E0),
      'steps': [
        '1. Call emergency services (999) immediately',
        '2. Move person to cool, shaded area',
        '3. Remove excess clothing',
        '4. Cool rapidly with any means available',
        '5. Apply ice packs to neck, armpits, groin',
        '6. Fan the person while wetting skin',
        '7. Immerse in cool water if possible',
        '8. Monitor body temperature if possible',
        '9. Stop cooling if shivering starts',
        '10. Give fluids only if conscious and able to swallow',
      ],
      'warning': 'Heat stroke is life-threatening - act fast!',
    },
    {
      'title': 'Shock',
      'subtitle': 'Circulatory Failure',
      'icon': Icons.bolt_rounded,
      'color': Color(0xFFAD1457),
      'bgColor': Color(0xFFFCE4EC),
      'steps': [
        '1. Call emergency services (999)',
        '2. Have person lie down on back',
        '3. Elevate legs 12 inches if no head/spinal injury',
        '4. Keep person warm with blanket',
        '5. Do not give food or drink',
        '6. Loosen tight clothing',
        '7. Monitor breathing and pulse',
        '8. Turn head to side if vomiting',
        '9. Reassure and keep calm',
        '10. Treat any visible injuries',
      ],
      'warning': 'Signs: pale, cool skin, rapid breathing, weak pulse',
    },
    {
      'title': 'Nosebleed',
      'subtitle': 'Nasal Hemorrhage',
      'icon': Icons.bloodtype_rounded,
      'color': Color(0xFFFF5252),
      'bgColor': Color(0xFFFFECEC),
      'steps': [
        '1. Have person sit upright',
        '2. Lean slightly forward (not backward)',
        '3. Pinch the soft part of the nose',
        '4. Pinch for 10-15 minutes continuously',
        '5. Do not check if bleeding stopped',
        '6. Breathe through mouth',
        '7. Apply ice pack to nose/cheeks',
        '8. Avoid blowing nose after bleeding stops',
        '9. If bleeding continues after 20 min, seek help',
        '10. Seek medical help if frequent nosebleeds',
      ],
      'warning': 'Do NOT tilt head backward - blood can enter throat',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.rose50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: _AppColors.rose700),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'First Aid Guide',
          style: TextStyle(
            color: _AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _AppColors.rose100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.local_hospital_rounded,
                    size: 14, color: _AppColors.rose600),
                const SizedBox(width: 4),
                Text(
                  '${firstAidCategories.length} guides',
                  style: TextStyle(
                    fontSize: 12,
                    color: _AppColors.rose600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // AI Assistant Banner
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: _buildAIBanner(context),
          ),
          // Category Grid
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: firstAidCategories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _buildCategoryCard(context, firstAidCategories[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIBanner(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FirstAidChatbotScreen(),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF4D6D), Color(0xFFC9184A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _AppColors.rose500.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.smart_toy_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'First Aid Assistant',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      letterSpacing: -0.2,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Ask anything — AI-powered guidance',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(
      BuildContext context, Map<String, dynamic> category) {
    final color = category['color'] as Color;
    final bgColor = category['bgColor'] as Color;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FirstAidDetailScreen(category: category),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _AppColors.divider, width: 1),
          boxShadow: [
            BoxShadow(
              color: _AppColors.rose400.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(category['icon'] as IconData, color: color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category['title'] as String,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: _AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    category['subtitle'] as String,
                    style: const TextStyle(
                      fontSize: 12,
                      color: _AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.chevron_right_rounded, color: color, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Detail Screen ────────────────────────────────────────────────────────────

class FirstAidDetailScreen extends StatelessWidget {
  final Map<String, dynamic> category;

  const FirstAidDetailScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final color = category['color'] as Color;
    final bgColor = category['bgColor'] as Color;
    final steps = category['steps'] as List<String>;

    return Scaffold(
      backgroundColor: _AppColors.rose50,
      body: CustomScrollView(
        slivers: [
          // ── Sticky App Bar ──────────────────────────────────────────────
          SliverAppBar(
            pinned: true,
            expandedHeight: 160,
            backgroundColor: color,
            surfaceTintColor: Colors.transparent,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              title: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category['title'] as String,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.75)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 40, right: 24),
                    child: Icon(
                      category['icon'] as IconData,
                      size: 72,
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Body Content ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Warning Card
                  _buildWarningCard(),
                  const SizedBox(height: 20),

                  // Steps Header
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 20,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Emergency Steps',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Steps List
                  ...steps
                      .asMap()
                      .entries
                      .map((e) => _buildStep(e.value, e.key, color, bgColor)),

                  const SizedBox(height: 24),

                  // Emergency Call Button
                  _buildEmergencyButton(context, color),

                  const SizedBox(height: 14),

                  // Disclaimer
                  _buildDisclaimer(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: _AppColors.rose400.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _AppColors.rose500.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.warning_amber_rounded,
                color: _AppColors.rose600, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Important Warning',
                  style: TextStyle(
                    color: _AppColors.rose700,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category['warning'] as String,
                  style: const TextStyle(
                    color: _AppColors.rose600,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(String step, int index, Color color, Color bgColor) {
    // Extract step number vs text
    final parts = step.split('. ');
    final number = parts[0].replaceAll(RegExp(r'\D'), '');
    final text = parts.length > 1 ? parts.sublist(1).join('. ') : step;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _AppColors.divider),
          boxShadow: [
            BoxShadow(
              color: _AppColors.rose400.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  number,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: _AppColors.textPrimary,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyButton(BuildContext context, Color color) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.phone_rounded, color: _AppColors.rose500),
                  SizedBox(width: 8),
                  Text(
                    'Call Emergency',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ],
              ),
              content: const Text(
                'Call 999 for medical emergencies in Bangladesh',
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel',
                      style: TextStyle(color: _AppColors.textSecondary)),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Row(
                          children: [
                            Icon(Icons.phone_rounded, color: Colors.white),
                            SizedBox(width: 8),
                            Text('Calling emergency services...'),
                          ],
                        ),
                        backgroundColor: _AppColors.rose500,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _AppColors.rose500,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Call 999',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          );
        },
        icon: const Icon(Icons.phone_rounded, size: 20),
        label: const Text(
          'Call Emergency Services (999)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _AppColors.rose500,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
          shadowColor: _AppColors.rose500.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFE082), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded,
              color: Color(0xFFF57F17), size: 16),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Disclaimer: This guide is for educational purposes only. Always call emergency services for serious medical emergencies.',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: Color(0xFF795548),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
