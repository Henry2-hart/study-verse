

class OnboardingData {
  final String title;
  final String description;
  final String image;
  

  OnboardingData({
    required this.title,
    required this.description,
    required this.image,  
  });
}

final onboardingPages = [
  OnboardingData(
    title: "Manage Your Time",
    description: "Organize your classes and never miss a lecture.",
    image: "assets/images/onboarding1.jpg",
  ),
  OnboardingData(
    title: "Stay Ahead",
    description: "Get reminders before every class and event.",
    image: "assets/images/onboarding2.png",
   
  ),
  OnboardingData(
    title: "Learn Smarter",
    description: "organise well your materials for more streamlined learning",
    image: "assets/images/onboarding3.png",
    
  ),
];