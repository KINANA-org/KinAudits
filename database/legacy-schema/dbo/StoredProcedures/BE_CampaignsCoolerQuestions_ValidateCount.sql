






CREATE PROCEDURE [dbo].[BE_CampaignsCoolerQuestions_ValidateCount]
	@campaignManufacturerId bigInt,
	@questionId bigint
	
	AS
BEGIN

    if (
        SELECT COUNT(*)
        FROM campaignsManufacturersQuestions as CMQ
		Inner join manufacturersQuestions as MQ
		on MQ.surveyQuestionId = CMQ.surveyQuestionId
		Inner join surveysQuestions as SQ 
		On SQ.questionId= MQ.questionId and SQ.surveyId=1
        WHERE campaignManufacturerId=@campaignManufacturerId
		and SQ.isCoolerQuestion=1
		-- Added by Monem on 5/8/2017 to handle same question issue
		and SQ.isCoolerQuestion=1 and sq.questionId!=@questionId
    ) >0
    
        SELECT COUNT(DISTINCT CMQ.surveyQuestionId)'Count',M.manufacturerName 'Name'
	FROM campaignsManufacturersQuestions as CMQ
		Inner join manufacturersQuestions as MQ
		on MQ.surveyQuestionId = CMQ.surveyQuestionId
		Inner join surveysQuestions as SQ 
		On SQ.questionId= MQ.questionId and SQ.surveyId=1
		Inner JOIN campaignsManufacturers as CM
		On CM.campaignManufacturerId = CMQ.campaignManufacturerId
		Inner join manufacturers as M
		On M.manufacturerId = CM.manufacturerId
        WHERE CMQ.campaignManufacturerId=@campaignManufacturerId
		-- Added by Monem on 5/8/2017 to handle same question issue
		and SQ.isCoolerQuestion=1 and sq.questionId!=@questionId
	group by M.manufacturerName
    
    ELSE  SELECT  '0'as 'Count','Manufacturer'as 'Name'
	
END

GO

