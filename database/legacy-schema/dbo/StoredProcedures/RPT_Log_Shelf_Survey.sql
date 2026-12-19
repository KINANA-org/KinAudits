


CREATE PROCEDURE [dbo].[RPT_Log_Shelf_Survey]
@VisitID			int
AS
BEGIN
SELECT        
visitId, 
manufacturerId, 
ISNULL(NULLIF(manufacturerNameEN,''),manufacturerName) as manufacturerName, 
questionId, 
ISNULL(NULLIF(questionTextEN,''),questionShortText) as questionShortText, 
answer,
(SELECT        Convert(float,A1.answer)/Convert(float,IIF(A2.answer='0','1',A2.answer))*100
FROM            manufacturersSurveys AS A1 INNER JOIN
                         manufacturersQuestions AS N1 ON A1.surveyQuestionId = N1 .surveyQuestionId INNER JOIN
                         questions Q1 ON N1.questionId = Q1.questionId,
				manufacturersSurveys AS A2 INNER JOIN
                         manufacturersQuestions AS N2 ON A2.surveyQuestionId = N2 .surveyQuestionId INNER JOIN
                         questions Q2 ON N2.questionId = Q2.questionId
WHERE        (Q1.questionId=42) AND (A1.visitId = @VisitID) AND (N1.manufacturerId = X1.manufacturerId)
AND
(Q2.questionId=43) AND (A2.visitId = @VisitID) AND (N2.manufacturerId = X1.manufacturerId)
),(SELECT        Convert(varchar,(Convert(float,A1.answer)/IIF(A2.answer='0',1,CONVERT(float,A2.answer))))
FROM            manufacturersSurveys AS A1 INNER JOIN
                         manufacturersQuestions AS N1 ON A1.surveyQuestionId = N1 .surveyQuestionId INNER JOIN
                         questions Q1 ON N1.questionId = Q1.questionId,
				manufacturersSurveys AS A2 INNER JOIN
                         manufacturersQuestions AS N2 ON A2.surveyQuestionId = N2 .surveyQuestionId INNER JOIN
                         questions Q2 ON N2.questionId = Q2.questionId
WHERE        (Q1.questionId=42) AND (A1.visitId = @VisitID) AND (N1.manufacturerId = X1.manufacturerId)
AND
(Q2.questionId=43) AND (A2.visitId = @VisitID) AND (N2.manufacturerId = X1.manufacturerId)
) WarmPercent,(SELECT       Convert(varchar,(Convert(float,A1.answer)/IIF(A2.answer='0',1,CONVERT(float,A2.answer))))
FROM            manufacturersSurveys AS A1 INNER JOIN
                         manufacturersQuestions AS N1 ON A1.surveyQuestionId = N1 .surveyQuestionId INNER JOIN
                         questions Q1 ON N1.questionId = Q1.questionId,
				manufacturersSurveys AS A2 INNER JOIN
                         manufacturersQuestions AS N2 ON A2.surveyQuestionId = N2 .surveyQuestionId INNER JOIN
                         questions Q2 ON N2.questionId = Q2.questionId
WHERE        (Q1.questionId=46) AND (A1.visitId = @VisitID) AND (N1.manufacturerId = X1.manufacturerId)
AND
(Q2.questionId=47) AND (A2.visitId = @VisitID) AND (N2.manufacturerId = X1.manufacturerId)
) ColdPercent, questionOrder
FROM            RPT_SelectManufactureServeyQuestions X1
WHERE        (visitId = @VisitID) AND (questionId in (41,42,44,46))
ORDER BY questionOrder



END

GO

