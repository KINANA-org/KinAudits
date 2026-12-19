






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_CampaignsVisits_Delete]
	-- Add the parameters for the stored procedure here
	@campaignId bigInt,
	@visitId bigInt
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	delete  from campaignsVisits
	where campaignId = @campaignId
    AND visitId= @visitId

	--if (SELECT COUNT(campaignsVisits.visitId) from campaignsVisits
	--WHERE visitId= @visitId
	--) = 0 
 --   DELETE from visits WHERE visits.visitId = @visitId
END

GO

