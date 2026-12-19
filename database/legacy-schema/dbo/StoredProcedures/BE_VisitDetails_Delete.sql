






Create PROCEDURE [dbo].[BE_VisitDetails_Delete]
(
	@visitId bigint
)
AS
	SET NOCOUNT OFF;
  Delete manufacturersSurveys where visitId=@visitId
  delete brandsSurveys where visitId=@visitId
  delete productsSurveys where visitId=@visitId
  Delete visitDetails where visitId=@visitId
  DELETE campaignsVisits where visitId=@visitId
  Delete visits where visitId=@visitId

GO

