






Create PROCEDURE [dbo].[BE_Classifications_Delete]
     @classificationId bigInt
AS
	SET NOCOUNT OFF;

 
	Delete classifications 
	WHERE classificationId = @classificationId

GO

