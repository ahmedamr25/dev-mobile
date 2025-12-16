// lib/routes.dart

import 'package:baby_tracker/screens/appointments/add_appointment.dart';
import 'package:baby_tracker/screens/appointments/appointment_list.dart';
import 'package:baby_tracker/screens/auth/login.dart';
import 'package:baby_tracker/screens/auth/signup.dart';
import 'package:baby_tracker/screens/babies/add_baby.dart';
import 'package:baby_tracker/screens/babies/baby_detail.dart';
import 'package:baby_tracker/screens/feeding/add_feeding.dart';
import 'package:baby_tracker/screens/feeding/feeding_list.dart';
import 'package:baby_tracker/screens/home/dashboard.dart';
import 'package:baby_tracker/screens/measurements/add_measurement.dart';
import 'package:baby_tracker/screens/measurements/measurement_list.dart';
import 'package:baby_tracker/screens/milestones/milestone_list.dart';
import 'package:baby_tracker/screens/settings/help_screen.dart';
import 'package:baby_tracker/screens/settings/profile_screen.dart';
import 'package:baby_tracker/screens/settings/settings_screen.dart';
import 'package:baby_tracker/screens/vaccinations/add_vaccination.dart';
import 'package:baby_tracker/screens/vaccinations/vaccination_list.dart';
import 'package:flutter/cupertino.dart';

import 'Courbe/MeasurementchatScreen.dart';


class Routes {
  // Auth
  static const String login = '/';
  static const String register = '/register';

  // Bébés
  static const String dashboard = '/dashboard';
  static const String addBaby = '/addbaby';
  static const String babyDetail = '/babydetail';
  static const String editBaby = '/editbaby';

  // Mesures
  static const String measurementList = '/measurements';
  static const String addMeasurement = '/addmeasurement';
  static const String editMeasurement = '/editmeasurement';
  static const String measurementChart = '/measurementchart';

  // Vaccinations
  static const String vaccinationCalendar = '/vaccinationcalendar';
  static const String vaccinationList = '/vaccinations';
  static const String addVaccination = '/addvaccination';
  static const String editVaccination = '/editvaccination';

  // Rendez-vous
  static const String appointmentList = '/appointments';
  static const String addAppointment = '/addappointment';
  static const String editAppointment = '/editappointment';

  // Jalons
  static const String milestoneList = '/milestones';
  static const String addMilestone = '/addmilestone';
  static const String editMilestone = '/editmilestone';

  // Alimentation
  static const String feedingList = '/feeding';
  static const String addFeeding = '/addfeeding';
  static const String editFeeding = '/editfeeding';

  // Paramètres
  static const String settings = '/settings';
  static const String profile = '/profile';
  static const String help = '/help';

  // Navigation
  static Map<String, WidgetBuilder> getRoutes() {
    return {
      // Auth
      login: (context) => Login(),
      register: (context) => Signup(),

      // Bébés
      dashboard: (context) => Dashboard(),
      addBaby: (context) => Addbaby(),
      babyDetail: (context) => Babydetailscreen(),

      // Mesures
      measurementList: (context) => MeasurementListScreen(),
      addMeasurement: (context) => AddMeasurementScreen(),
      measurementChart: (context) => MeasurementChartScreen(),

      // Vaccinations
      vaccinationList: (context) => VaccinationListScreen(),
      addVaccination: (context) => AddVaccinationScreen(),

      // Rendez-vous
      appointmentList: (context) => AppointmentListScreen(),
      addAppointment: (context) => AddAppointmentScreen(),

      // Jalons
      milestoneList: (context) => MilestoneListScreen(),


      // Alimentation
      feedingList: (context) => FeedingLogListScreen(),
      addFeeding: (context) => AddFeedingScreen(),

      // Paramètres
      settings: (context) => SettingsScreen(),
      profile: (context) => ProfileScreen(),
      help: (context) => HelpScreen(),
    };
  }
}


