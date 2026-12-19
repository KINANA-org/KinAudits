






Create PROCEDURE [dbo].[BE_Classifications_ActivateDeactivate]
     @classificationId bigInt,
	 @isActive bit
AS
	SET NOCOUNT OFF;

 
	Update classifications 
	Set isActive = @isActive
	WHERE classificationId = @classificationId

GO

