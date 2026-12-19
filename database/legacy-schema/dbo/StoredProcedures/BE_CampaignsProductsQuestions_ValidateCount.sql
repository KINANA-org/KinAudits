






CREATE PROCEDURE [dbo].[BE_CampaignsProductsQuestions_ValidateCount]
	@campaingProductId bigInt,
	@questionId bigInt

	
	AS
BEGIN

    if (
        SELECT COUNT(*)
        FROM campaignsProductsQuestions CPQ
			-- Added by Monem on 5/8/2017 to handle same question issue
	Inner join productsQuestions as PQ
	on PQ.surveyQuestionId= CPQ.surveyQuestionId
        WHERE campaignProductId=@campaingProductId
			-- Added by Monem on 5/8/2017 to handle same question issue
	and PQ.questionId!=@questionId
    ) >0
    
        SELECT COUNT(Distinct CPQ.surveyQuestionId)'Count',P.productName 'Name'
	from campaignsProductsQuestions as CPQ
	Inner join campaignsProducts as CP
	on CP.campaignProductId= CPQ.campaignProductId
	Inner join products as P
	on P.productId = CP.productId
	-- Added by Monem on 5/8/2017 to handle same question issue
	Inner join productsQuestions as PQ
	on PQ.surveyQuestionId= CPQ.surveyQuestionId


	where CPQ.campaignProductId = @campaingProductId 
	-- Added by Monem on 5/8/2017 to handle same question issue
	and PQ.questionId!=@questionId
	group by P.productName 
    
    ELSE  SELECT  '0'as 'Count','Product'as 'Name'
	
END

GO

