CREATE PROCEDURE [dbo].[MOB_Finish_WriteManufacturersSurveys]
(
			 @surveyQuestionId  bigint
           , @visitId bigint
           , @answer nvarchar(255)
		   , @answerEN nvarchar(255)
           
)
AS
	SET NOCOUNT OFF;
	 BEGIN TRY
INSERT INTO [dbo].[manufacturersSurveys]
           ([surveyQuestionId]
           ,[visitId]
           ,[answer]
		   ,[answerEN]
           )
     VALUES
           (@surveyQuestionId
           ,@visitId
           ,@answer
		   ,@answerEN
           )
 
  END TRY
BEGIN CATCH
UPDATE [manufacturersSurveys] SET [answer] =@answer,[answerEN] =@answerEN WHERE (([surveyQuestionId] = @surveyQuestionId) and [visitId]=@visitId) 
END CATCH;

GO

