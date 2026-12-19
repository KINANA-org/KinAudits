


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Log_Coolers_Normal]
@VisitID				int
AS
BEGIN
SELECT        X2.manufacturerId,ISNULL(NULLIF(manufacturers.manufacturerNameEN,''),manufacturers.manufacturerName) as manufacturerName, X1.visitId, 
			  X2.questionId, ISNULL(NULLIF(questions.questionTextEN,''),questions.questionText) as questionText, 
                         surveysQuestions.questionOrder, X1.coolerId, X1.answer,
(SELECT        Convert(float,A1.answer)
FROM            coolersSurveys AS A2 INNER JOIN
                         coolersQuestions as N2 ON A2.surveyQuestionId = N2.surveyQuestionId CROSS JOIN
                         coolersSurveys AS A1 INNER JOIN
                         coolersQuestions AS N1 ON A1.surveyQuestionId = N1.surveyQuestionId
						 Where N1.questionId=57 and N2.questionId=52 and A1.visitId=@VisitID AND A2.visitId=@VisitID AND A1.coolerId=X1.coolerId and A2.coolerId=X1.coolerId
						 and N1.manufacturerId=X2.manufacturerId and N2.manufacturerId=X2.manufacturerId

) EmptyShelves,
(SELECT        Convert(float,A1.answer)
FROM            coolersSurveys AS A2 INNER JOIN
                         coolersQuestions as N2 ON A2.surveyQuestionId = N2.surveyQuestionId CROSS JOIN
                         coolersSurveys AS A1 INNER JOIN
                         coolersQuestions AS N1 ON A1.surveyQuestionId = N1.surveyQuestionId
						 Where N1.questionId=55 and N2.questionId=52 and A1.visitId=@VisitID AND A2.visitId=@VisitID AND A1.coolerId=X1.coolerId and A2.coolerId=X1.coolerId
						 and N1.manufacturerId=X2.manufacturerId and N2.manufacturerId=X2.manufacturerId

) DamageShelves,
(SELECT       CONVERT(float,A2.answer)
FROM            coolersSurveys AS A2 INNER JOIN
                         coolersQuestions as N2 ON A2.surveyQuestionId = N2.surveyQuestionId CROSS JOIN
                         coolersSurveys AS A1 INNER JOIN
                         coolersQuestions AS N1 ON A1.surveyQuestionId = N1.surveyQuestionId
						 Where N1.questionId=55 and N2.questionId=52 and A1.visitId=@VisitID AND A2.visitId=@VisitID AND A1.coolerId=X1.coolerId and A2.coolerId=X1.coolerId
						 and N1.manufacturerId=X2.manufacturerId and N2.manufacturerId=X2.manufacturerId

) AllShelves

FROM            coolersSurveys X1 INNER JOIN
                         coolersQuestions X2 ON X1.surveyQuestionId = X2.surveyQuestionId INNER JOIN
                         manufacturers ON X2.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         questions ON X2.questionId = questions.questionId INNER JOIN
                         surveysQuestions ON questions.questionId = surveysQuestions.questionId
WHERE        (X1.visitId = @VisitID) AND (questions.questionId IN (49, 53, 58, 60, 62, 64,52, 57,55))


END

GO

