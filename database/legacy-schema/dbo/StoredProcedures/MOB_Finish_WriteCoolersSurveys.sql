CREATE PROCEDURE [dbo].[MOB_Finish_WriteCoolersSurveys]
(
			 @surveyQuestionId  bigint
           , @visitId bigint
           , @answer nvarchar(255)
		   , @answerEN nvarchar(255)
		   ,@coolerNo bigint
		   ,@isCoolerAnswer bit
          
)
AS
	SET NOCOUNT OFF;
	
	 BEGIN TRY
INSERT INTO [dbo].[manufacturersSurveys]
           ([surveyQuestionId]
           ,[visitId]
           ,[answer]
		   ,[answerEN]
		   ,coolerEntityNo
		   ,isCoolerAnswer
           )
     VALUES
           (@surveyQuestionId
           ,@visitId
           ,@answer
		   ,@answerEN
		   ,@coolerNo
		   ,@isCoolerAnswer
           )
 
  END TRY
BEGIN CATCH
UPDATE [manufacturersSurveys] SET [answer] =@answer,[answerEN] =@answerEN  WHERE (([surveyQuestionId] = @surveyQuestionId) and [visitId]=@visitId) 
END CATCH;

GO

