






Create PROCEDURE [dbo].[BE_reportSets_Delete]
@reportSetId bigINt	  
AS
	SET NOCOUNT ON;
DELETE from reportSets
WHERE reportSetId =@reportSetId

GO

