
CREATE PROCEDURE [dbo].[MOB_WriteCoolersSurveys]
(
			 @surveyQuestionId  bigint
           , @visitId bigint
           , @answer nvarchar(255)
		   ,@coolerNo bigint
           , @remarks  nvarchar(255)
)
AS
	SET NOCOUNT OFF;
	 BEGIN TRY
INSERT INTO [dbo].[coolersSurveys]
           ([surveyQuestionId]
           ,[visitId]
		   ,[coolerId]
           ,[answer]
           ,[remarks])
     VALUES
           (@surveyQuestionId
           ,@visitId
		   ,@coolerNo
           ,@answer
           ,@remarks)

END TRY
BEGIN CATCH
UPDATE [coolersSurveys] SET [answer] =@answer WHERE (([surveyQuestionId] = @surveyQuestionId) and [visitId]=@visitId and [coolerId]=@coolerNo) 
END CATCH;

GO

