// DTOs mirroring KinAudits.Application.FieldSurvey contracts (camelCase JSON).

List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
    (v as List? ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

class AuthUser {
  final String userId, userName;
  final int? employeeId;
  final String? employeeName;
  AuthUser.fromJson(Map<String, dynamic> j)
      : userId = j['userId'],
        userName = j['userName'],
        employeeId = j['employeeId'],
        employeeName = j['employeeName'];
}

class VisitPlan {
  final int total, remaining;
  final List<PlanCity> cities;
  VisitPlan.fromJson(Map<String, dynamic> j)
      : total = j['counters']['totalVisitsCount'],
        remaining = j['counters']['remainingVisitsCount'],
        cities = _list(j['cities'], PlanCity.fromJson);
}

class PlanCity {
  final int cityId;
  final String cityName;
  final List<PlanRegion> regions;
  PlanCity.fromJson(Map<String, dynamic> j)
      : cityId = j['cityId'], cityName = j['cityName'], regions = _list(j['regions'], PlanRegion.fromJson);
}

class PlanRegion {
  final int regionId;
  final String regionName;
  final List<PlanDistrict> districts;
  PlanRegion.fromJson(Map<String, dynamic> j)
      : regionId = j['regionId'], regionName = j['regionName'], districts = _list(j['districts'], PlanDistrict.fromJson);
}

class PlanDistrict {
  final int districtId;
  final String districtName;
  final List<PlanOutlet> outlets;
  PlanDistrict.fromJson(Map<String, dynamic> j)
      : districtId = j['districtId'], districtName = j['districtName'], outlets = _list(j['outlets'], PlanOutlet.fromJson);
}

class PlanOutlet {
  final int outletId;
  final String outletName;
  final String? outletAddress, outletImagePath, outletTypeName, chainName;
  final List<PlanVisit> visits;
  PlanOutlet.fromJson(Map<String, dynamic> j)
      : outletId = j['outletId'],
        outletName = j['outletName'],
        outletAddress = j['outletAddress'],
        outletImagePath = j['outletImagePath'],
        outletTypeName = j['outletTypeName'],
        chainName = j['chainName'],
        visits = _list(j['visits'], PlanVisit.fromJson);
}

class PlanVisit {
  final int visitId, outletId, visitFreqNo;
  final DateTime assignedDate;
  PlanVisit.fromJson(Map<String, dynamic> j)
      : visitId = j['visitId'],
        outletId = j['outletId'],
        visitFreqNo = j['visitFreqNo'],
        assignedDate = DateTime.parse(j['assignedDate']);
}

class SurveyChoice {
  final int choiceId;
  final String text, textEn;
  SurveyChoice.fromJson(Map<String, dynamic> j)
      : choiceId = j['choiceId'], text = j['choiceText'], textEn = j['choiceTextEn'];
}

class SurveyQuestion {
  final int surveyQuestionId, questionId, dependQuestionId, typeId;
  final String shortText;
  final List<SurveyChoice> choices;
  SurveyQuestion.fromJson(Map<String, dynamic> j)
      : surveyQuestionId = j['surveyQuestionId'],
        questionId = j['questionId'],
        dependQuestionId = j['dependQuestionId'] ?? 0,
        typeId = j['questionTypeId'],
        shortText = j['questionShortText'],
        choices = _list(j['choices'], SurveyChoice.fromJson);
}

class SurveyManufacturer {
  final int manufacturerId;
  final String name;
  final List<SurveyQuestion> questions, coolerQuestions;
  SurveyManufacturer.fromJson(Map<String, dynamic> j)
      : manufacturerId = j['manufacturerId'],
        name = j['manufacturerName'],
        questions = _list(j['manufacturersQuestions'], SurveyQuestion.fromJson),
        coolerQuestions = _list(j['coolersQuestions'], SurveyQuestion.fromJson);
}

class SurveyProduct {
  final int productId;
  final String? productName;
  final String categoryName, sizeDisplayText;
  final List<SurveyQuestion> questions;
  SurveyProduct.fromJson(Map<String, dynamic> j)
      : productId = j['productId'],
        productName = j['productName'],
        categoryName = j['categoryName'],
        sizeDisplayText = j['sizeDisplayText'],
        questions = _list(j['productsQuestions'], SurveyQuestion.fromJson);
}

class SurveyBrand {
  final int brandId;
  final String name;
  final List<SurveyQuestion> questions;
  final List<SurveyProduct> products;
  late String segmentName;
  SurveyBrand.fromJson(Map<String, dynamic> j)
      : brandId = j['brandId'],
        name = j['brandName'],
        questions = _list(j['brandsQuestions'], SurveyQuestion.fromJson),
        products = _list(j['products'], SurveyProduct.fromJson);
}

class SurveyStructure {
  final int visitId;
  final List<SurveyManufacturer> manufacturers;
  final List<SurveyBrand> brands; // flattened industry → segment → brand
  SurveyStructure.fromJson(Map<String, dynamic> j)
      : visitId = j['visitId'],
        manufacturers = _list(j['manufacturers'], SurveyManufacturer.fromJson),
        brands = [
          for (final ind in (j['industries'] as List? ?? const []))
            for (final seg in (ind['segments'] as List? ?? const []))
              for (final b in (seg['brands'] as List? ?? const []))
                SurveyBrand.fromJson(b)..segmentName = seg['segmentName'],
        ];
}

/// One answer: value = Arabic/raw, valueEn = English/raw (MOB-112).
class Answer {
  final String value, valueEn;
  const Answer(this.value, this.valueEn);
  Map<String, dynamic> toJson(int id) => {'id': id, 'value': value, 'valueEn': valueEn};
}
