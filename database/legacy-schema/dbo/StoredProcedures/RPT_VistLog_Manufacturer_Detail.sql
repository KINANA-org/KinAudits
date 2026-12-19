



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_VistLog_Manufacturer_Detail]
@visitId			int
AS
BEGIN

SELECT        
			manufacturers.manufacturerId, ISNULL(NULLIF(CAST(manufacturers.manufacturerNameEN as nvarchar(MAX)),''), manufacturers.manufacturerName) as manufacturerName, 
			manufacturersQuestions.questionId,  ISNULL(NULLIF(CAST(questions.questionTextEN as nvarchar),''), questions.questionText) as questionText, 
            ISNULL(NULLIF(CAST(manufacturersSurveys.answerEN as nvarchar),''), manufacturersSurveys.answer) as answer, 
			manufacturersSurveys.visitId
FROM            manufacturers INNER JOIN
                         manufacturersQuestions ON manufacturers.manufacturerId = manufacturersQuestions.manufacturerId INNER JOIN
                         manufacturersSurveys ON manufacturersQuestions.surveyQuestionId = manufacturersSurveys.surveyQuestionId INNER JOIN
                         questions ON manufacturersQuestions.questionId = questions.questionId
WHERE        (manufacturersSurveys.visitId = @visitId) AND (manufacturersSurveys.isCoolerAnswer=0)

END

GO

