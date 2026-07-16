import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faqs = [
    _Faq(
      category: 'App Usage',
      question: 'How do I scan a cashew leaf?',
      answer:
          'Open the Leaf Analyzer from the dashboard. Tap "Take Photo" to use your camera or "Upload" to choose from gallery. Hold the phone steady and make sure the leaf fills most of the frame in good lighting.',
    ),
    _Faq(
      category: 'App Usage',
      question: 'What does "Saved offline" mean?',
      answer:
          'Your scan was saved on your device. When you connect to the internet, it will automatically upload to the cloud. You can still view it in History while offline.',
    ),
    _Faq(
      category: 'App Usage',
      question: 'Can I use the app without internet?',
      answer:
          'Yes. Leaf scanning and viewing past scans work fully offline. The Chat Assistant and cloud sync require an internet connection.',
    ),
    _Faq(
      category: 'Diseases',
      question: 'What is Anthracnose?',
      answer:
          'Anthracnose (Colletotrichum gloeosporioides) causes dark brown to black spots on leaves, flowers, and nuts. It thrives in humid conditions. Use copper-based fungicides like Mancozeb at the first sign of infection.',
    ),
    _Faq(
      category: 'Diseases',
      question: 'What is Powdery Mildew?',
      answer:
          'Powdery mildew appears as white powdery patches on young leaves and shoots. Spray with sulfur-based fungicides or wettable sulfur. Improve air circulation by pruning dense canopy.',
    ),
    _Faq(
      category: 'Diseases',
      question: 'What is Leaf Miner?',
      answer:
          'Leaf miner larvae tunnel inside leaves, creating winding white trails. Collect and burn affected leaves. Use systemic insecticides like Imidacloprid if infestation is severe.',
    ),
    _Faq(
      category: 'Diseases',
      question: 'What is Gummosis?',
      answer:
          'Gummosis causes gum or resin to ooze from the stem or trunk, often due to fungal infection or bark damage. Remove affected bark, apply Bordeaux paste, and improve drainage around the tree.',
    ),
    _Faq(
      category: 'Farm Management',
      question: 'When is the best time to harvest cashews?',
      answer:
          'Harvest when the cashew apple turns yellow, orange, or red and the nut (kidney-shaped) falls naturally. In Tanzania, the main harvest season runs from September to January.',
    ),
    _Faq(
      category: 'Farm Management',
      question: 'How should I space cashew trees?',
      answer:
          'Plant at 10m × 10m spacing (100 trees/hectare) for improved varieties. Traditional varieties need 12m × 12m. Proper spacing improves air circulation, reducing disease risk.',
    ),
    _Faq(
      category: 'Farm Management',
      question: 'What fertilizer should I use?',
      answer:
          'Apply NPK (20:10:10) at 500g per tree twice a year — once at the start of rains and once mid-season. Add compost or farmyard manure to improve soil health. Always do a soil test first if possible.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<_Faq>>{};
    for (final faq in _faqs) {
      grouped.putIfAbsent(faq.category, () => []).add(faq);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('help_center'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...grouped.entries.map((entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      entry.key,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                    ),
                  ),
                  ...entry.value.map((faq) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          childrenPadding: const EdgeInsets.fromLTRB(
                              16, 0, 16, 16),
                          title: Text(
                            faq.question,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          children: [
                            Text(
                              faq.answer,
                              style: const TextStyle(
                                  fontSize: 13, height: 1.5),
                            ),
                          ],
                        ),
                      )),
                ],
              )),
          const Divider(height: 32),
          Card(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.support_agent,
                          color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      Text('contact_support'.tr(),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'For technical support or feedback, reach us at:',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'support@cashewcare.ai',
                    style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Faq {
  final String category;
  final String question;
  final String answer;
  const _Faq(
      {required this.category,
      required this.question,
      required this.answer});
}
