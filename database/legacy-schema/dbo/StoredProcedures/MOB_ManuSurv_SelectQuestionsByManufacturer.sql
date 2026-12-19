-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_ManuSurv_SelectQuestionsByManufacturer]
	-- Add the parameters for the stored procedure here
	@manufacturerId bigint,
	@visitId bigint
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT      distinct  manufacturersQuestions.questionId,manufacturersQuestions.surveyQuestionId,surveysQuestions.questionOrder
FROM            manufacturersQuestions INNER JOIN
                         surveysQuestions ON manufacturersQuestions.questionId = surveysQuestions.questionId
			 inner join campaignsManufacturersQuestions on campaignsManufacturersQuestions.surveyQuestionId=manufacturersQuestions.surveyQuestionId
			 inner join campaignsManufacturers on campaignsManufacturers.campaignManufacturerId=campaignsManufacturersQuestions.campaignManufacturerId
			 inner join campaignsVisits on campaignsVisits.campaignId=campaignsManufacturers.campaignId
WHERE        (manufacturersQuestions.manufacturerId = @manufacturerId and surveysQuestions.surveyId=1) and manufacturersQuestions.isActive=1 and surveysQuestions.isCoolerQuestion=0
				and campaignsVisits.visitId=@visitId
ORDER BY surveysQuestions.questionOrder
END

GO

