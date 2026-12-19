







CREATE PROCEDURE [dbo].[BE_CampaignsManufacturersQuestions_Insert]

	@campaingManufacturerId bigInt,
	@questionId bigInt,
	@manufacturerId bigInt,
	@reportSetId bigInt,
	@surveyId int

	AS
BEGIN

     
    if( (SELECT COUNT(*) from manufacturersQuestions as BQ
	inner join reportsQuestions as RQ
	On RQ.questionId = BQ.questionId
	WHERE BQ.manufacturerId = @manufacturerId and RQ.questionId = @questionId) = 0)
	
	BEGIN
	
	insert into manufacturersQuestions([manufacturerId],[questionId],[isActive])
	SELECT @manufacturerId, @questionId,1 --from reportsQuestions WHERE reportId = @reportId  
	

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
		Update manufacturersQuestions
	set manufacturersQuestions.isActive = 1
	WHERE manufacturersQuestions.manufacturerId = @manufacturerId
	and manufacturersQuestions.questionId = @questionId

		END
	begin try
	Insert Into campaignsManufacturersQuestions 
	([campaignManufacturerId],[reportSetId],[surveyQuestionId])

	SELECT @campaingManufacturerId,@reportSetId, manufacturersQuestions.surveyQuestionId 
	FROM manufacturersQuestions 
	Inner JOIN questions as Q
	On Q.questionId = manufacturersQuestions.questionId
	--Inner join reportsQuestions as  RQ
	--On RQ.questionId = Q.questionId
	WHERE manufacturersQuestions.manufacturerId = @manufacturerId
	and manufacturersQuestions.questionId = @questionId
	
	
	end try
	begin catch 
	end catch

	
END

GO

