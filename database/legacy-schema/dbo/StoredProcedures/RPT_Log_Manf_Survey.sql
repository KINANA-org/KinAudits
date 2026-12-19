


CREATE PROCEDURE [dbo].[RPT_Log_Manf_Survey]
@VisitID			int
AS
BEGIN
SELECT        
visitId, 
manufacturerId,
ISNULL(NULLIF(manufacturerNameEN,''),manufacturerName) as manufacturerName, 
questionId, 
ISNULL(NULLIF(questionTextEn,''),questionShortText) as questionShortText
, answer
, questionOrder, 
ROW_NUMBER() Over(Order By questionId) as Serial
FROM            RPT_SelectManufactureServeyQuestions
WHERE        (visitId = @VisitID) AND (questionId = 23 OR
                         questionId = 33 OR
                         questionId = 36 OR
                         questionId = 73 OR
                         questionId = 26 OR
                         questionId = 35 OR
                         questionId = 39 OR
                         questionId = 72)
END

GO

