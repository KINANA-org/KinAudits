
CREATE PROCEDURE [dbo].[MOB_WriteBrandsSurveys]
(
			 @surveyQuestionId  bigint
           , @visitId bigint
           , @answer nvarchar(255)
           , @remarks  nvarchar(255)
)
AS
	SET NOCOUNT OFF;
	 BEGIN TRY
INSERT INTO [dbo].[brandsSurveys]
           ([surveyQuestionId]
           ,[visitId]
           ,[answer]
           ,[remarks])
     VALUES
           (@surveyQuestionId
           ,@visitId
           ,@answer
           ,@remarks)
 
 END TRY
BEGIN CATCH
UPDATE [brandsSurveys] SET [answer] =@answer WHERE (([surveyQuestionId] = @surveyQuestionId) and [visitId]=@visitId) 
END CATCH;

GO

