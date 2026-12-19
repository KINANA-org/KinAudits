



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_VistLog_Manufacture_Cooler_Detail]
@visitId			int,
@manufacturerId		int
AS
BEGIN

SELECT      manufacturersSurveys.coolerEntityNo,  
			manufacturers.manufacturerId, ISNULL(NULLIF(CAST(manufacturers.manufacturerNameEN as nvarchar),''), manufacturers.manufacturerName) as manufacturerName, 
			manufacturersQuestions.questionId,  ISNULL(NULLIF(CAST(questions.questionTextEN as nvarchar),''), questions.questionText) as questionText, 
            ISNULL(NULLIF(CAST(manufacturersSurveys.answerEN as nvarchar),''), manufacturersSurveys.answer) as answer, 
			manufacturersSurveys.visitId
FROM            manufacturers INNER JOIN
                         manufacturersQuestions ON manufacturers.manufacturerId = manufacturersQuestions.manufacturerId INNER JOIN
                         manufacturersSurveys ON manufacturersQuestions.surveyQuestionId = manufacturersSurveys.surveyQuestionId INNER JOIN
                         questions ON manufacturersQuestions.questionId = questions.questionId
WHERE   (manufacturersSurveys.isCoolerAnswer=1) AND    (manufacturersSurveys.visitId = @visitId)   and (manufacturers.manufacturerId=@manufacturerId)

END

GO

