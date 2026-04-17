import 'package:ai/options_screen.dart';
import 'package:ai/shared_pref.dart';
import 'package:flutter/material.dart';

class WriteYourName extends StatefulWidget {
  const WriteYourName({super.key});

  @override
  State<WriteYourName> createState() => _WriteYourNameState();
}

class _WriteYourNameState extends State<WriteYourName> {
  final TextEditingController nameController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kiddy bot مساعد الى للأطفال'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  hintText: 'اكتب اسمك',
                  disabledBorder: OutlineInputBorder(),
                  enabledBorder: OutlineInputBorder(),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (nameController.text.isNotEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم حفظ الاسم: ${nameController.text}'),
                      ),
                    );
                    CachedHelper.setUserName(nameController.text);
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (context) => const OptionsScreen(),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('الرجاء ادخال اسمك'),
                      ),
                    );
                  }
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
