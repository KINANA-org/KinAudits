






CREATE PROCEDURE [dbo].[BE_CampaignsProductsQuestions_Insert]
	@campaingProductId bigInt,
	@questionId bigInt,
	@productId bigInt,
	@reportSetId bigInt,
	@surveyId int

	AS
BEGIN
	
	--Insert Into campaignsProductsQuestions 
	--([campaignProductId],[reportSetId],[surveyQuestionId])

	--SELECT @campaingProductId,@reportSetId, productsQuestions.surveyQuestionId FROM productsQuestions 
	--WHERE productsQuestions.productId = @productId
	--and productsQuestions.questionId = @questionId


	--Update productsQuestions
	--set productsQuestions.isActive = 1
	--WHERE productsQuestions.productId = @productId
	--and productsQuestions.questionId = @questionId

	--END






     
    if( (SELECT COUNT(*) from productsQuestions as PQ
	inner join reportsQuestions as RQ
	On RQ.questionId = PQ.questionId
	WHERE PQ.productId = @productId and RQ.questionId = @questionId) = 0)
	
	BEGIN
	
	insert into productsQuestions ([productId],[questionId],[isActive])
	SELECT @productId, @questionId,1 --from reportsQuestions WHERE reportId = @reportId  
	
	END
	
	else 
	BEGIN
		Update productsQuestions
	set productsQuestions.isActive = 1
	WHERE productsQuestions.productId = @productId
	and productsQuestions.questionId = @questionId

		END
	
	Insert Into campaignsProductsQuestions 
	([campaignProductId],[reportSetId],[surveyQuestionId])

	SELECT @campaingProductId,@reportSetId, productsQuestions.surveyQuestionId 
	FROM productsQuestions 
	Inner JOIN questions as Q
	On Q.questionId = productsQuestions.questionId
	--Inner join reportsQuestions as  RQ
	--On RQ.questionId = Q.questionId
	WHERE productsQuestions.productId = @productId
	and productsQuestions.questionId = @questionId




	END

GO

