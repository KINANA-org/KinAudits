







CREATE PROCEDURE [dbo].[BE_CampaignsBrandsQuestions_Insert]

	@campaingBrandId bigInt,
	@reportId bigInt,
	@brandId bigInt,
	@reportSetId bigInt,
	@surveyId int

	AS
BEGIN

     
    if( (SELECT COUNT(*) from brandsQuestions as BQ
	inner join reportsQuestions as RQ
	On RQ.questionId = BQ.questionId
	WHERE BQ.brandId = @brandId and RQ.questionId = @reportId) = 0)
	
	BEGIN
	
	insert into brandsQuestions ([brandId],[questionId],[isActive])
	SELECT @brandId, @reportId,1 --from reportsQuestions WHERE reportId = @reportId  
	

	--Insert Into campaignsBrandsQuestions 
	--([campaignBrandId],[reportSetId],[surveyQuestionId])

	--SELECT @campaingBrandId,@reportSetId, brandsQuestions.surveyQuestionId 
	--FROM brandsQuestions 
	--Inner JOIN questions as Q
	--On Q.questionId = brandsQuestions.questionId
	--Inner join reportsQuestions as  RQ
	--On RQ.questionId = Q.questionId
	--WHERE brandsQuestions.brandId = @brandId
	--and RQ.reportId = @reportId
	END
	
	else 
	BEGIN
		Update brandsQuestions
	set brandsQuestions.isActive = 1
	WHERE brandsQuestions.brandId = @brandId
	and brandsQuestions.questionId = @reportId

		END
	
	Insert Into campaignsBrandsQuestions 
	([campaignBrandId],[reportSetId],[surveyQuestionId])

	SELECT @campaingBrandId,@reportSetId, brandsQuestions.surveyQuestionId 
	FROM brandsQuestions 
	Inner JOIN questions as Q
	On Q.questionId = brandsQuestions.questionId
	--Inner join reportsQuestions as  RQ
	--On RQ.questionId = Q.questionId
	WHERE brandsQuestions.brandId = @brandId
	and brandsQuestions.questionId = @reportId
	
	

	
END

GO

