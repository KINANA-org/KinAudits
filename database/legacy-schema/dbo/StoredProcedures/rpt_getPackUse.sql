


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_getPackUse]
	-- Add the parameters for the stored procedure here
@packuseId		int
AS
BEGIN

SELECT        packUseNameEN, packUseId
FROM            packUses
WHERE        (packUseId = @packuseId)

END

GO

