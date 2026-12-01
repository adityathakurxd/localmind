/// Regression cases for answer accuracy on the Project Northstar document.
///
/// Each layer is checked separately:
/// - [calculation]: exact results LocalMind computes itself (host tests).
/// - [retrieved]: text that must be in one of the retrieved passages
///   (on-device test with the real embedding model).
/// - [answerContains] / [answerContainsAny]: what Gemma's answer must say
///   (on-device test with the real models).
class NorthstarCase {
  const NorthstarCase(
    this.question, {
    this.calculation = const [],
    this.retrieved,
    this.answerContains = const [],
    this.answerContainsAny = const [],
    this.answerPercentages,
  });

  final String question;
  final List<String> calculation;
  final String? retrieved;
  final List<String> answerContains;
  final List<String> answerContainsAny;

  /// When set, every percentage in the answer must round (to two decimals)
  /// to one of these, so a contradicting figure fails.
  final List<double>? answerPercentages;
}

const northstarCases = [
  NorthstarCase(
    'How many subscribers did the channel have in June 2026?',
    retrieved: 'Subscribers 21,750',
    answerContains: ['21,750'],
  ),
  NorthstarCase(
    'What was the percentage increase in monthly views between April and '
    'May?',
    calculation: ['+46,000 (+34.85%)'],
    retrieved: 'Monthly Views 178,000',
    answerContains: ['34.85'],
    answerPercentages: [34.85],
  ),
  NorthstarCase(
    'What was the subscriber growth between January and June in absolute '
    'numbers?',
    calculation: ['8,400 → 21,750', '+13,350'],
    retrieved: 'Subscribers 8,400',
    answerContains: ['13,350'],
  ),
  NorthstarCase(
    'What was the subscriber growth between January and June in percentage '
    'terms?',
    calculation: ['+158.93%'],
    retrieved: 'Subscribers 8,400',
    answerContains: ['158.93'],
    answerPercentages: [158.93],
  ),
  NorthstarCase(
    'Which month experienced the biggest subscriber growth?',
    calculation: ['Largest increase: April 2026 (+3,600'],
    retrieved: 'Subscribers 15,800',
    answerContains: ['April'],
  ),
  NorthstarCase(
    'Which month had the highest monthly views?',
    calculation: ['Highest Monthly Views: June 2026 with 214,000'],
    retrieved: 'Monthly Views 214,000',
    answerContains: ['June'],
  ),
  NorthstarCase(
    'Why did the creator decide against increasing publishing frequency?',
    retrieved: 'not to increase publishing frequency further',
    answerContainsAny: ['further', 'efficient'],
  ),
  NorthstarCase(
    'What is the price and launch date of the first paid course?',
    retrieved: '₹2,499',
    answerContains: ['2,499', 'October 2026'],
  ),
  NorthstarCase(
    'Was Instagram growth discussed?',
    answerContainsAny: ['not', 'no '],
  ),
  NorthstarCase(
    'What was the subscriber growth between January and June, in absolute '
    'numbers and percentage terms? Also, which month experienced the biggest '
    'growth?',
    calculation: ['+13,350 (+158.93%)', 'Largest increase: April 2026'],
    retrieved: 'Subscribers 21,750',
    answerContains: ['13,350', '158.93', 'April'],
    answerPercentages: [158.93],
  ),
];
