CREATE PROCEDURE [dbo].[MOB_Finish_WriteBrandsSurveys]
(
			 @surveyQuestionId  bigint
           , @visitId bigint
           , @answer nvarchar(255)
		   , @answerEN nvarchar(255)

           
)
AS
	SET NOCOUNT OFF;
	 BEGIN TRY
INSERT INTO [dbo].[brandsSurveys]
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
UPDATE [brandsSurveys] SET [answer] =@answer , [answerEN]=@answerEN where (([surveyQuestionId] = @surveyQuestionId) and [visitId]=@visitId) 
END CATCH;

GO

