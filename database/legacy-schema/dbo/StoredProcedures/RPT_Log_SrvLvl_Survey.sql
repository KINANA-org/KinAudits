


CREATE PROCEDURE [dbo].[RPT_Log_SrvLvl_Survey]
@VisitID			int
AS
BEGIN
SELECT        visitId, 
			  manufacturerId, 
			  ISNULL(NULLIF(manufacturerNameEN,''),manufacturerName) as manufacturerName, 
			  questionId, 
			  ISNULL(NULLIF(questionTextEN,''),questionShortText) as questionShortText, 
			  answer, 
			  questionOrder, ROW_NUMBER() Over(Order By questionId) as Serial
FROM            RPT_SelectManufactureServeyQuestions
WHERE        (visitId = @VisitID) AND (questionId = 70 OR
                         questionId = 74 OR
                         questionId = 76 OR
                         questionId = 77 OR
                         questionId = 78 OR
                         questionId = 79)
ORDER BY questionOrder
END

GO

