






CREATE PROCEDURE [dbo].[BE_CampaignsBrandsQuestions_ValidateCount]
	@campaignBrandId bigInt,
	@questionId bigInt
	
	AS
BEGIN

    if (
        SELECT COUNT(*)
        FROM CampaignsBrandsQuestions CBQ
		 -- Added by Monem on 5/8/2017 to handle same question issue
	inner join brandsQuestions BQ on BQ.surveyQuestionId=CBQ.surveyQuestionId
        WHERE campaignBrandId=@campaignBrandId
			-- Added by Monem on 5/8/2017 to handle same question issue
	and BQ.questionId!=@questionId
    ) >0
    
        SELECT COUNT(Distinct CBQ.surveyQuestionId)'Count',B.brandName 'Name'
	from CampaignsBrandsQuestions as CBQ
	Inner join campaignsBrands as CB
	on CB.campaignBrandId= CBQ.campaignBrandId
	Inner join brands as B
	on B.brandId = CB.brandId
		-- Added by Monem on 5/8/2017 to handle same question issue
	inner join brandsQuestions BQ on BQ.surveyQuestionId=CBQ.surveyQuestionId

	where CBQ.campaignBrandId = @campaignBrandId
	-- Added by Monem on 5/8/2017 to handle same question issue
	
	and BQ.questionId!=@questionId


	group by b.brandName
    
    ELSE  SELECT  '0'as 'Count','Brand'as 'Name'
	
END

GO

